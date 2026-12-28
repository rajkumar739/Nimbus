//
//  FaceVerificationService.swift
//  Nimbus
//
//  Production verification workflow coordinator.
//  Validates live camera frames, checks user registration,
//  aggregates multi-frame embeddings, and compares with registered identity.
//

import UIKit
import AVFoundation

public protocol FaceVerificationServiceDelegate: AnyObject {
    /// Real-time quality updates for user guidance (centering, distance, tilt, etc.).
    func verificationService(_ service: FaceVerificationService, didUpdateQuality assessment: FaceQualityAssessment)
    
    /// Incremental progress indicator for captured frames (e.g. 1/3, 2/3, 3/3).
    func verificationService(_ service: FaceVerificationService, didCaptureFrame current: Int, total: Int)
    
    /// Fired when identity verification completes with match / no-match outcome.
    func verificationService(_ service: FaceVerificationService, didCompleteVerification result: FaceVerificationResult)
    
    /// Fired when verification fails due to error (e.g. not registered, camera denied, timeout).
    func verificationService(_ service: FaceVerificationService, didFailWithError error: FaceError)
}

public final class FaceVerificationService: NSObject {
    
    // MARK: - Dependencies
    
    private let cameraManager: FaceCameraManager
    private let detector: FaceDetectorProtocol
    private let qualityChecker: FaceQualityCheckerProtocol
    private let embeddingManager: FaceEmbeddingManagerProtocol
    private let verifier: FaceVerifierProtocol
    private let storage: FaceStorageProtocol
    private let configuration: FaceConfiguration
    
    // MARK: - State
    
    public weak var delegate: FaceVerificationServiceDelegate?
    
    private var targetUserId: String = ""
    private var registeredFace: RegisteredFace?
    private var targetROI: CGRect?
    
    private var collectedEmbeddings: [[Float]] = []
    private var lastCaptureTimestamp: TimeInterval = 0
    private var isVerifying = false
    private var isCompleted = false
    private var isBusyProcessingFrame = false
    
    // MARK: - Initializer
    
    public init(
        cameraManager: FaceCameraManager,
        detector: FaceDetectorProtocol? = nil,
        qualityChecker: FaceQualityCheckerProtocol? = nil,
        embeddingManager: FaceEmbeddingManagerProtocol? = nil,
        verifier: FaceVerifierProtocol? = nil,
        storage: FaceStorageProtocol? = nil,
        configuration: FaceConfiguration = .default
    ) {
        self.configuration = configuration
        self.cameraManager = cameraManager
        self.detector = detector ?? MLKitFaceDetector(configuration: configuration)
        self.qualityChecker = qualityChecker ?? FaceQualityChecker(configuration: configuration)
        self.embeddingManager = embeddingManager ?? FaceEmbeddingManager(configuration: configuration)
        self.verifier = verifier ?? FaceVerifier(configuration: configuration)
        self.storage = storage ?? FaceStorageService()
        super.init()
        
        self.cameraManager.delegate = self
    }
    
    // MARK: - Public Control Methods
    
    /// Initiates live face verification against the registered face for the specified user.
    public func startVerification(
        userId: String,
        targetROI: CGRect? = nil
    ) {
        self.targetUserId = userId
        self.targetROI = targetROI
        
        // 1. Verify that user is actually registered first
        guard let registeredFace = storage.getFace(for: userId) else {
            DispatchQueue.main.async {
                self.delegate?.verificationService(self, didFailWithError: .faceNotRegistered(userId: userId))
            }
            return
        }
        
        self.registeredFace = registeredFace
        self.collectedEmbeddings.removeAll()
        self.lastCaptureTimestamp = 0
        self.isVerifying = true
        self.isCompleted = false
        self.isBusyProcessingFrame = false
        
        cameraManager.startCapture()
    }
    
    /// Cancels active verification and stops camera.
    public func cancel() {
        isVerifying = false
        isCompleted = true
        cameraManager.stopCapture()
    }
    
    /// Resets state for retrying verification.
    public func reset() {
        collectedEmbeddings.removeAll()
        lastCaptureTimestamp = 0
        isCompleted = false
        isVerifying = true
        cameraManager.resumeProcessing()
    }
    
    // MARK: - Frame Processing Pipeline
    
    private func processFrame(
        sampleBuffer: CMSampleBuffer,
        pixelBuffer: CVPixelBuffer,
        orientation: CGImagePropertyOrientation
    ) {
        guard isVerifying, !isCompleted else { return }
        
        guard !isBusyProcessingFrame else { return }
        isBusyProcessingFrame = true
        
        detector.detectFaces(in: sampleBuffer, orientation: orientation) { [weak self] result in
            guard let self = self, self.isVerifying, !self.isCompleted else {
                self?.isBusyProcessingFrame = false
                return
            }
            
            switch result {
            case .failure(let error):
                self.isBusyProcessingFrame = false
                DispatchQueue.main.async {
                    self.delegate?.verificationService(self, didFailWithError: error)
                }
                
            case .success(let faces):
                // 1. Quality evaluation
                let assessment = self.qualityChecker.evaluate(faces: faces, targetROI: self.targetROI)
                
                DispatchQueue.main.async {
                    self.delegate?.verificationService(self, didUpdateQuality: assessment)
                }
                
                // 2. Collect frame if quality satisfied
                if assessment.isValid, let face = assessment.detectedFace {
                    self.handleValidFaceFrame(face: face, pixelBuffer: pixelBuffer)
                } else {
                    self.isBusyProcessingFrame = false
                }
            }
        }
    }
    
    private func handleValidFaceFrame(face: DetectedFace, pixelBuffer: CVPixelBuffer) {
        let currentTime = Date().timeIntervalSince1970
        guard currentTime - lastCaptureTimestamp >= configuration.minimumFrameInterval else {
            isBusyProcessingFrame = false
            return
        }
        
        lastCaptureTimestamp = currentTime
        
        embeddingManager.extractEmbedding(
            from: pixelBuffer,
            faceBoundingBox: face.normalizedBoundingBox
        ) { [weak self] result in
            guard let self = self, self.isVerifying, !self.isCompleted else {
                self?.isBusyProcessingFrame = false
                return
            }
            
            switch result {
            case .failure(let error):
                print("[FaceVerificationService] Warning: Frame embedding extraction failed: \(error.localizedDescription)")
                self.isBusyProcessingFrame = false
                
            case .success(let embedding):
                self.collectedEmbeddings.append(embedding)
                
                let currentCount = self.collectedEmbeddings.count
                let requiredCount = self.configuration.requiredConsecutiveFrames
                
                DispatchQueue.main.async {
                    self.delegate?.verificationService(self, didCaptureFrame: currentCount, total: requiredCount)
                }
                
                if currentCount >= requiredCount {
                    self.finalizeVerification()
                } else {
                    self.isBusyProcessingFrame = false
                }
            }
        }
    }
    
    // MARK: - Finalize Verification
    
    private func finalizeVerification() {
        isCompleted = true
        isVerifying = false
        cameraManager.pauseProcessing()
        
        guard let registeredFace = self.registeredFace else {
            DispatchQueue.main.async {
                self.delegate?.verificationService(self, didFailWithError: .faceNotRegistered(userId: self.targetUserId))
            }
            return
        }
        
        // 1. Aggregate candidate embeddings from multiple frames
        let liveEmbedding = embeddingManager.aggregateEmbeddings(collectedEmbeddings)
        
        // 2. Perform biometric comparison
        let verificationResult = verifier.verify(
            candidate: liveEmbedding,
            targetUserFace: registeredFace,
            threshold: configuration.verificationSimilarityThreshold
        )
        
        DispatchQueue.main.async {
            self.delegate?.verificationService(self, didCompleteVerification: verificationResult)
        }
    }
}

// MARK: - FaceCameraManagerDelegate

extension FaceVerificationService: FaceCameraManagerDelegate {
    public func cameraManager(
        _ manager: FaceCameraManager,
        didOutput sampleBuffer: CMSampleBuffer,
        pixelBuffer: CVPixelBuffer,
        orientation: CGImagePropertyOrientation
    ) {
        processFrame(sampleBuffer: sampleBuffer, pixelBuffer: pixelBuffer, orientation: orientation)
    }
    
    public func cameraManager(_ manager: FaceCameraManager, didFailWithError error: FaceError) {
        DispatchQueue.main.async {
            self.delegate?.verificationService(self, didFailWithError: error)
        }
    }
}
