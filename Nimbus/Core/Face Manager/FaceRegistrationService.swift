//
//  FaceRegistrationService.swift
//  Nimbus
//
//  Production registration workflow coordinator.
//  Orchestrates live frame ingestion, Google ML Kit face detection,
//  strict quality evaluation, active anti-spoofing liveness tracking,
//  and biometric FaceRecognitionId generation from validated live camera frames.
//

import UIKit
import AVFoundation

public protocol FaceRegistrationServiceDelegate: AnyObject {
    /// Live feedback on face alignment, pose, size, and instructions for the user.
    func registrationService(_ service: FaceRegistrationService, didUpdateQuality assessment: FaceQualityAssessment)
    
    /// Incremental progress as valid frames are captured (e.g. 1/4, 2/4...).
    func registrationService(_ service: FaceRegistrationService, didCaptureFrame current: Int, total: Int)
    
    /// Fired when registration succeeds with final result.
    func registrationService(_ service: FaceRegistrationService, didCompleteRegistration result: FaceRegistrationResult)
    
    /// Fired when an unrecoverable error occurs (e.g. duplicate face, permission denied, timeout).
    func registrationService(_ service: FaceRegistrationService, didFailWithError error: FaceError)
}

public final class FaceRegistrationService: NSObject {
    
    // MARK: - Dependencies
    
    private let cameraManager: FaceCameraManager
    private let detector: FaceDetectorProtocol
    private let qualityChecker: FaceQualityCheckerProtocol
    private let embeddingManager: FaceEmbeddingManagerProtocol
    private let verifier: FaceVerifierProtocol
    private let storage: FaceStorageProtocol
    private let configuration: FaceConfiguration
    private let stabilityTracker: FaceStabilityTracker
    private let livenessDetector: FaceLivenessDetector
    
    // MARK: - State & Hard Guard Flags
    
    public weak var delegate: FaceRegistrationServiceDelegate?
    
    public private(set) var isLiveCameraFrame: Bool = false
    public private(set) var isFaceValid: Bool = false
    public private(set) var isLivenessPassed: Bool = false
    public private(set) var isStableFace: Bool = false
    
    private var targetUserId: String = ""
    private var targetUserName: String = ""
    private var targetROI: CGRect?
    
    private var cachedValidatedPixelBuffer: CVPixelBuffer?
    private var cachedValidatedFace: DetectedFace?
    private var cachedQualityScore: Float = 0.0
    
    private var isRegistering = false
    private var isCompleted = false
    private var isBusyProcessingFrame = false
    private var lastFrameDispatchTime: TimeInterval = 0
    private var framesReceivedCount: Int = 0
    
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
        self.stabilityTracker = FaceStabilityTracker(
            requiredConsecutiveFrames: configuration.requiredConsecutiveFrames,
            maxCenterDelta: 0.06,
            maxAngleDelta: 6.0,
            maxTimeIntervalBetweenFrames: 0.4
        )
        self.livenessDetector = FaceLivenessDetector()
        super.init()
        
        self.cameraManager.delegate = self
    }
    
    // MARK: - Public Control Methods
    
    /// Starts live registration for the specified user ID and full name.
    public func startRegistration(
        userId: String,
        userName: String,
        targetROI: CGRect? = nil
    ) {
        print("[FaceRegistrationService] 🚀 startRegistration() initiated for userId: '\(userId)', name: '\(userName)'")
        self.targetUserId = userId
        self.targetUserName = userName
        self.targetROI = targetROI
        
        resetInternalState()
        self.isRegistering = true
        self.isCompleted = false
        
        cameraManager.startCapture()
    }
    
    /// Cancels active registration and stops camera stream.
    public func cancel() {
        print("[FaceRegistrationService] ⏹️ cancel() called")
        isRegistering = false
        isCompleted = true
        resetInternalState()
        cameraManager.stopCapture()
    }
    
    /// Resets state to retry registration.
    public func reset() {
        print("[FaceRegistrationService] 🔄 reset() called")
        resetInternalState()
        isCompleted = false
        isRegistering = true
        cameraManager.resumeProcessing()
    }
    
    private func resetInternalState() {
        isLiveCameraFrame = false
        isFaceValid = false
        isLivenessPassed = false
        isStableFace = false
        cachedValidatedPixelBuffer = nil
        cachedValidatedFace = nil
        cachedQualityScore = 0.0
        stabilityTracker.reset()
        livenessDetector.reset()
        isBusyProcessingFrame = false
        framesReceivedCount = 0
        lastFrameDispatchTime = 0
    }
    
    // MARK: - Required Face Validation Logic (Reusable)
    
    /// Validates a single detected face against quality criteria.
    public func validateDetectedFace(_ face: DetectedFace) -> FaceQualityAssessment {
        let isChallenging = livenessDetector.currentStage != .initialAlignment && livenessDetector.currentStage != .passed
        return qualityChecker.validateDetectedFace(face, targetROI: targetROI, isChallengingLiveness: isChallenging)
    }
    
    /// Checks if face is centered within the target preview area.
    public func isFaceCentered(_ face: DetectedFace) -> Bool {
        return qualityChecker.isFaceCentered(face, targetROI: targetROI)
    }
    
    /// Checks if face is within acceptable distance and size bounds.
    public func isFaceLargeEnough(_ face: DetectedFace) -> Bool {
        return qualityChecker.isFaceLargeEnough(face, targetROI: targetROI)
    }
    
    /// Checks if head pose Euler angles are within valid straight-facing range.
    public func isFaceAngleValid(_ face: DetectedFace) -> Bool {
        return qualityChecker.isFaceAngleValid(face)
    }
    
    /// Checks if face has been stably detected across required consecutive frames.
    public func isFaceStable() -> Bool {
        return stabilityTracker.isFaceStable()
    }
    
    // MARK: - Hard Guard Capture Method
    
    /// Captures the validated live camera frame once ALL hard guard criteria are strictly satisfied:
    /// 1. isLiveCameraFrame == true (sourced solely from live AVCaptureVideoDataOutput)
    /// 2. isFaceValid == true (single face, in frame, minimum size, aligned)
    /// 3. isLivenessPassed == true (active human biological action verified; static photos rejected)
    /// 4. isStableFace == true (settled stably in oval across required consecutive frames)
    public func captureValidatedFace() -> (pixelBuffer: CVPixelBuffer, face: DetectedFace)? {
        guard isLiveCameraFrame == true,
              isFaceValid == true,
              isLivenessPassed == true,
              isStableFace == true else {
            print("[FaceRegistrationService] 🚫 HARD GUARD FAILED: isLiveCameraFrame=\(isLiveCameraFrame), isFaceValid=\(isFaceValid), isLivenessPassed=\(isLivenessPassed), isStableFace=\(isStableFace). Capture aborted.")
            return nil
        }
        
        guard let pixelBuffer = cachedValidatedPixelBuffer,
              let face = cachedValidatedFace else {
            print("[FaceRegistrationService] ⚠️ Validated frame or face missing from cache.")
            return nil
        }
        
        cameraManager.pauseProcessing()
        return (pixelBuffer, face)
    }
    
    /// Generates biometric FaceRecognitionId and embedding from the validated live face image.
    public func generateFaceRecognitionId(
        from pixelBuffer: CVPixelBuffer,
        face: DetectedFace,
        completion: @escaping (Result<FaceRegistrationResult, FaceError>) -> Void
    ) {
        print("[FaceRegistrationService] 🧬 generateFaceRecognitionId() extracting embedding from validated frame...")
        
        embeddingManager.extractEmbedding(
            from: pixelBuffer,
            faceBoundingBox: face.normalizedBoundingBox
        ) { [weak self] embeddingResult in
            guard let self = self else { return }
            
            switch embeddingResult {
            case .failure(let error):
                print("[FaceRegistrationService] ❌ Failed to extract embedding: \(error.localizedDescription)")
                completion(.failure(error))
                
            case .success(let embedding):
                guard !embedding.isEmpty else {
                    print("[FaceRegistrationService] ❌ Extracted embedding vector was empty")
                    completion(.failure(.embeddingGenerationFailed("Biometric embedding vector is empty.")))
                    return
                }
                
                // MARK: - [COMMENTED OUT] Duplicate Face Check
                // Commented out so that a single person can register face across different employee codes.
                /*
                let existingFaces = self.storage.getAllFaces().filter { $0.userId != self.targetUserId }
                print("[FaceRegistrationService] 🔍 Checking for duplicate faces across \(existingFaces.count) profiles...")
                let duplicateCheck = self.verifier.checkForDuplicate(
                    candidate: embedding,
                    registeredFaces: existingFaces,
                    threshold: self.configuration.duplicateRejectionThreshold
                )
                
                if duplicateCheck.isDuplicate, let matched = duplicateCheck.matchedFace {
                    print("[FaceRegistrationService] ❌ Duplicate face detected! Matched user: '\(matched.userId)', similarity: \(duplicateCheck.similarity)")
                    completion(.failure(.duplicateFaceDetected(matchedUserId: matched.userId, similarity: duplicateCheck.similarity)))
                    return
                }
                */
                print("[FaceRegistrationService] ℹ️ Duplicate face check bypassed: Single person can register with different emp codes.")
                
                // 2. Generate Base64 FaceRecognitionId and face thumbnail
                let faceRecognitionId = embedding.toBase64Embedding()
                let thumbnail = self.embeddingManager.createThumbnail(
                    from: pixelBuffer,
                    faceBoundingBox: face.normalizedBoundingBox
                )
                let thumbnailBase64 = thumbnail?.jpegData(compressionQuality: 0.75)?.base64EncodedString()
                
                let registeredProfile = RegisteredFace(
                    userId: self.targetUserId,
                    userName: self.targetUserName,
                    embedding: embedding,
                    thumbnailBase64: thumbnailBase64,
                    metadata: ["faceRecognitionId": faceRecognitionId]
                )
                
                do {
                    try self.storage.saveFace(registeredProfile)
                    print("[FaceRegistrationService] 💾 Registered face saved locally with FaceRecognitionId: '\(faceRecognitionId.prefix(20))...'")
                    
                    let result = FaceRegistrationResult(
                        userId: self.targetUserId,
                        userName: self.targetUserName,
                        faceRecognitionId: faceRecognitionId,
                        registeredFace: registeredProfile,
                        capturedFramesCount: self.stabilityTracker.currentStableCount,
                        averageQualityScore: self.cachedQualityScore > 0 ? self.cachedQualityScore : 1.0
                    )
                    
                    self.isCompleted = true
                    completion(.success(result))
                } catch {
                    print("[FaceRegistrationService] ❌ Storage failed: \(error.localizedDescription)")
                    completion(.failure(.storageFailed(error.localizedDescription)))
                }
            }
        }
    }
    
    /// High-level method to capture current validated live face and generate FaceRecognitionId.
    public func startCaptureOfValidatedFace(completion: ((Result<FaceRegistrationResult, FaceError>) -> Void)? = nil) {
        guard let validated = captureValidatedFace() else {
            let err = FaceError.faceQualityFailed(reason: "Hard guard check failed: Face is not confirmed as a real live person or not stable.")
            DispatchQueue.main.async {
                self.delegate?.registrationService(self, didFailWithError: err)
            }
            completion?(.failure(err))
            return
        }
        
        generateFaceRecognitionId(from: validated.pixelBuffer, face: validated.face) { [weak self] result in
            guard let self = self else { return }
            DispatchQueue.main.async {
                switch result {
                case .success(let registrationResult):
                    self.delegate?.registrationService(self, didCompleteRegistration: registrationResult)
                    completion?(.success(registrationResult))
                case .failure(let error):
                    self.delegate?.registrationService(self, didFailWithError: error)
                    completion?(.failure(error))
                }
            }
        }
    }
    
    // MARK: - Frame Processing Pipeline
    
    private func logValidationFailure(_ reason: String) {
        print("[FaceValidation] ❌ Frame rejected: \(reason)")
    }
    
    private func processFrame(
        sampleBuffer: CMSampleBuffer,
        pixelBuffer: CVPixelBuffer,
        orientation: CGImagePropertyOrientation
    ) {
        guard isRegistering, !isCompleted else { return }
        
        // Mark as genuine live camera frame
        isLiveCameraFrame = true
        framesReceivedCount += 1
        let now = Date().timeIntervalSince1970
        
        // Timeout protection for busy detector
        if isBusyProcessingFrame {
            if now - lastFrameDispatchTime > 0.35 {
                isBusyProcessingFrame = false
            } else {
                return
            }
        }
        
        isBusyProcessingFrame = true
        lastFrameDispatchTime = now
        
        detector.detectFaces(in: sampleBuffer, orientation: orientation) { [weak self] result in
            guard let self = self, self.isRegistering, !self.isCompleted else {
                self?.isBusyProcessingFrame = false
                return
            }
            
            switch result {
            case .failure(let error):
                self.logValidationFailure("ML Kit detection error: \(error.localizedDescription)")
                self.isFaceValid = false
                self.isLivenessPassed = false
                self.isStableFace = false
                self.stabilityTracker.reset()
                self.livenessDetector.reset()
                self.cachedValidatedPixelBuffer = nil
                self.cachedValidatedFace = nil
                self.isBusyProcessingFrame = false
                DispatchQueue.main.async {
                    self.delegate?.registrationService(self, didFailWithError: error)
                }
                
            case .success(let faces):
                // 1. Strict single-face count verification
                if faces.isEmpty {
                    self.logValidationFailure("0 faces detected in live camera frame.")
                    self.isFaceValid = false
                    self.isLivenessPassed = false
                    self.isStableFace = false
                    self.stabilityTracker.reset()
                    self.livenessDetector.reset()
                    self.cachedValidatedPixelBuffer = nil
                    self.cachedValidatedFace = nil
                    self.isBusyProcessingFrame = false
                    
                    let assessment = FaceQualityAssessment(status: .noFace, qualityScore: 0.0)
                    DispatchQueue.main.async {
                        self.delegate?.registrationService(self, didUpdateQuality: assessment)
                    }
                    return
                }
                
                if faces.count > 1 {
                    self.logValidationFailure("Multiple faces detected (\(faces.count)). Registration requires exactly 1 face.")
                    self.isFaceValid = false
                    self.isLivenessPassed = false
                    self.isStableFace = false
                    self.stabilityTracker.reset()
                    self.livenessDetector.reset()
                    self.cachedValidatedPixelBuffer = nil
                    self.cachedValidatedFace = nil
                    self.isBusyProcessingFrame = false
                    
                    let assessment = FaceQualityAssessment(status: .multipleFaces(count: faces.count), qualityScore: 0.0)
                    DispatchQueue.main.async {
                        self.delegate?.registrationService(self, didUpdateQuality: assessment)
                    }
                    return
                }
                
                guard let face = faces.first else {
                    self.isBusyProcessingFrame = false
                    return
                }
                
                // 2. Validate face quality, size, frame bounds, and landmarks
                let isChallenging = self.livenessDetector.currentStage != .initialAlignment && self.livenessDetector.currentStage != .passed
                let assessment = self.qualityChecker.validateDetectedFace(face, targetROI: self.targetROI, isChallengingLiveness: isChallenging)
                
                if !assessment.isValid {
                    self.logValidationFailure("Quality evaluation rejected: \(assessment.status.userGuidanceMessage)")
                    self.isFaceValid = false
                    self.isLivenessPassed = false
                    self.isStableFace = false
                    self.stabilityTracker.reset()
                    self.livenessDetector.reset()
                    self.cachedValidatedPixelBuffer = nil
                    self.cachedValidatedFace = nil
                    self.isBusyProcessingFrame = false
                    
                    DispatchQueue.main.async {
                        self.delegate?.registrationService(self, didUpdateQuality: assessment)
                    }
                    return
                }
                
                self.isFaceValid = true
                
                // 3. Active Liveness & Anti-Spoofing Challenge Processing
                let livenessStage = self.livenessDetector.processFrame(face: face, timestamp: now)
                
                switch livenessStage {
                case .initialAlignment:
                    self.isLivenessPassed = false
                    self.isStableFace = false
                    self.cachedValidatedPixelBuffer = nil
                    self.cachedValidatedFace = nil
                    self.isBusyProcessingFrame = false
                    
                    let detectingAssessment = FaceQualityAssessment(status: .detecting, qualityScore: assessment.qualityScore, detectedFace: face)
                    DispatchQueue.main.async {
                        self.delegate?.registrationService(self, didUpdateQuality: detectingAssessment)
                    }
                    
                case .challenging(let type):
                    self.isLivenessPassed = false
                    self.isStableFace = false
                    self.cachedValidatedPixelBuffer = nil
                    self.cachedValidatedFace = nil
                    self.isBusyProcessingFrame = false
                    
                    let challengeAssessment = FaceQualityAssessment(status: .livenessChallenge(prompt: type.promptText), qualityScore: assessment.qualityScore, detectedFace: face)
                    DispatchQueue.main.async {
                        self.delegate?.registrationService(self, didUpdateQuality: challengeAssessment)
                    }
                    
                case .returningToCenter:
                    self.isLivenessPassed = false
                    self.isStableFace = false
                    self.cachedValidatedPixelBuffer = nil
                    self.cachedValidatedFace = nil
                    self.isBusyProcessingFrame = false
                    
                    let returnAssessment = FaceQualityAssessment(status: .livenessReturningToCenter, qualityScore: assessment.qualityScore, detectedFace: face)
                    DispatchQueue.main.async {
                        self.delegate?.registrationService(self, didUpdateQuality: returnAssessment)
                    }
                    
                case .passed:
                    self.isLivenessPassed = true
                    
                    // 4. Liveness confirmed! Update consecutive frame stability tracker
                    let isStable = self.stabilityTracker.update(with: assessment, timestamp: now)
                    self.isStableFace = isStable
                    
                    if isStable {
                        // All 4 criteria met: isLiveCameraFrame, isFaceValid, isLivenessPassed, isStableFace!
                        self.cachedValidatedPixelBuffer = pixelBuffer
                        self.cachedValidatedFace = face
                        self.cachedQualityScore = assessment.qualityScore
                        self.isBusyProcessingFrame = false
                        
                        let readyAssessment = FaceQualityAssessment(status: .valid, qualityScore: assessment.qualityScore, detectedFace: face)
                        DispatchQueue.main.async {
                            self.delegate?.registrationService(self, didUpdateQuality: readyAssessment)
                        }
                    } else {
                        // Stabilizing straight face after liveness
                        self.cachedValidatedPixelBuffer = nil
                        self.cachedValidatedFace = nil
                        self.isBusyProcessingFrame = false
                        
                        let stabilizingAssessment = FaceQualityAssessment(status: .unstable, qualityScore: assessment.qualityScore, detectedFace: face)
                        DispatchQueue.main.async {
                            self.delegate?.registrationService(self, didUpdateQuality: stabilizingAssessment)
                        }
                    }
                    
                case .failed(let reason):
                    self.logValidationFailure("Liveness challenge failed: \(reason)")
                    self.isLivenessPassed = false
                    self.isStableFace = false
                    self.stabilityTracker.reset()
                    self.cachedValidatedPixelBuffer = nil
                    self.cachedValidatedFace = nil
                    self.isBusyProcessingFrame = false
                    
                    let failedAssessment = FaceQualityAssessment(status: .staticPhotoRejected, qualityScore: 0.0, detectedFace: face)
                    DispatchQueue.main.async {
                        self.delegate?.registrationService(self, didUpdateQuality: failedAssessment)
                    }
                }
            }
        }
    }
}

// MARK: - FaceCameraManagerDelegate

extension FaceRegistrationService: FaceCameraManagerDelegate {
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
            self.delegate?.registrationService(self, didFailWithError: error)
        }
    }
}
