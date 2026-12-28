//
//  FaceManager.swift
//  Nimbus
//
//  Unified Facade for all Face Operations.
//  Other modules (Registration, Punch In, Punch Out) interact solely with
//  FaceManager and remain completely decoupled from camera, ML Kit, embeddings,
//  duplicate checks, and biometric verification logic.
//

import UIKit
import AVFoundation

// MARK: - Feature Delegates

public protocol FaceRegistrationDelegate: AnyObject {
    func faceRegistration(didUpdateQuality assessment: FaceQualityAssessment)
    func faceRegistration(didCaptureFrame current: Int, total: Int)
    func faceRegistration(didSucceedWith result: FaceRegistrationResult)
    func faceRegistration(didFailWith error: FaceError)
}

public protocol FaceVerificationDelegate: AnyObject {
    func faceVerification(didUpdateQuality assessment: FaceQualityAssessment)
    func faceVerification(didCaptureFrame current: Int, total: Int)
    func faceVerification(didCompleteWith result: FaceVerificationResult)
    func faceVerification(didFailWith error: FaceError)
}

// MARK: - FaceManager Facade

public final class FaceManager {
    
    // MARK: - Singleton
    
    public static let shared = FaceManager()
    
    // MARK: - Components
    
    private var configuration: FaceConfiguration
    private let cameraManager: FaceCameraManager
    private let detector: FaceDetectorProtocol
    private let qualityChecker: FaceQualityCheckerProtocol
    private let embeddingManager: FaceEmbeddingManagerProtocol
    private let verifier: FaceVerifierProtocol
    private let storage: FaceStorageProtocol
    
    private var registrationService: FaceRegistrationService?
    private var verificationService: FaceVerificationService?
    
    private weak var activeRegistrationDelegate: FaceRegistrationDelegate?
    private weak var activeVerificationDelegate: FaceVerificationDelegate?
    
    // MARK: - Initializer
    
    public init(
        configuration: FaceConfiguration = .default,
        cameraManager: FaceCameraManager? = nil,
        detector: FaceDetectorProtocol? = nil,
        qualityChecker: FaceQualityCheckerProtocol? = nil,
        embeddingManager: FaceEmbeddingManagerProtocol? = nil,
        verifier: FaceVerifierProtocol? = nil,
        storage: FaceStorageProtocol? = nil
    ) {
        self.configuration = configuration
        self.cameraManager = cameraManager ?? FaceCameraManager(configuration: configuration)
        self.detector = detector ?? MLKitFaceDetector(configuration: configuration)
        self.qualityChecker = qualityChecker ?? FaceQualityChecker(configuration: configuration)
        self.embeddingManager = embeddingManager ?? FaceEmbeddingManager(configuration: configuration)
        self.verifier = verifier ?? FaceVerifier(configuration: configuration)
        self.storage = storage ?? FaceStorageService()
    }
    
    // MARK: - Configuration
    
    /// Updates configuration parameters.
    public func updateConfiguration(_ configuration: FaceConfiguration) {
        self.configuration = configuration
    }
    
    // MARK: - Preview Binding
    
    /// Attaches live camera preview to the provided container view.
    public func attachPreview(to containerView: UIView) {
        cameraManager.attachPreview(to: containerView)
    }
    
    /// Attaches live camera preview to the provided container view and starts the video stream.
    public func startPreview(previewView: UIView) {
        attachPreview(to: previewView)
        cameraManager.startCapture()
    }
    
    /// Updates camera preview bounds when view layout changes.
    public func updatePreviewBounds(to rect: CGRect) {
        cameraManager.updatePreviewBounds(to: rect)
    }
    
    // MARK: - Registration Flow
    
    /// Starts live face registration for a user with preview binding and quality guidance.
    /// Rejects duplicate registrations across the existing face database automatically.
    public func startRegistration(
        userId: String,
        userName: String,
        previewView: UIView,
        targetROI: CGRect? = nil,
        delegate: FaceRegistrationDelegate
    ) {
        self.activeRegistrationDelegate = delegate
        self.activeVerificationDelegate = nil
        
        attachPreview(to: previewView)
        
        let service = FaceRegistrationService(
            cameraManager: cameraManager,
            detector: detector,
            qualityChecker: qualityChecker,
            embeddingManager: embeddingManager,
            verifier: verifier,
            storage: storage,
            configuration: configuration
        )
        service.delegate = self
        self.registrationService = service
        
        service.startRegistration(userId: userId, userName: userName, targetROI: targetROI)
    }
    
    // MARK: - Verification Flow
    
    /// Starts live face verification for a user with preview binding and quality guidance.
    /// Compares the candidate live face with the user's stored registered embedding.
    public func startVerification(
        userId: String,
        previewView: UIView,
        targetROI: CGRect? = nil,
        delegate: FaceVerificationDelegate
    ) {
        self.activeVerificationDelegate = delegate
        self.activeRegistrationDelegate = nil
        
        attachPreview(to: previewView)
        
        let service = FaceVerificationService(
            cameraManager: cameraManager,
            detector: detector,
            qualityChecker: qualityChecker,
            embeddingManager: embeddingManager,
            verifier: verifier,
            storage: storage,
            configuration: configuration
        )
        service.delegate = self
        self.verificationService = service
        
        service.startVerification(userId: userId, targetROI: targetROI)
    }
    
    // MARK: - Control Actions
    
    /// Cancels any active face registration or verification operation and turns off camera.
    public func cancel() {
        registrationService?.cancel()
        verificationService?.cancel()
        cameraManager.stopCapture()
    }
    
    /// Retries the current active operation.
    public func retry() {
        registrationService?.reset()
        verificationService?.reset()
    }
    
    // MARK: - Face Validation & Capture Operations
    
    /// Validates detected face against all quality constraints.
    public func validateDetectedFace(_ face: DetectedFace, targetROI: CGRect? = nil) -> FaceQualityAssessment {
        return qualityChecker.validateDetectedFace(face, targetROI: targetROI)
    }
    
    /// Checks if face is centered in ROI.
    public func isFaceCentered(_ face: DetectedFace, targetROI: CGRect? = nil) -> Bool {
        return qualityChecker.isFaceCentered(face, targetROI: targetROI)
    }
    
    /// Checks if face is large enough.
    public func isFaceLargeEnough(_ face: DetectedFace, targetROI: CGRect? = nil) -> Bool {
        return qualityChecker.isFaceLargeEnough(face, targetROI: targetROI)
    }
    
    /// Checks if face angle is within tolerance.
    public func isFaceAngleValid(_ face: DetectedFace) -> Bool {
        return qualityChecker.isFaceAngleValid(face)
    }
    
    /// Checks if the face is currently stable across consecutive frames.
    public func isFaceStable() -> Bool {
        return registrationService?.isFaceStable() ?? false
    }
    
    // MARK: - Hard Guard State Accessors
    
    /// Hard Guard: Sourced directly from live AVCaptureVideoDataOutput.
    public var isLiveCameraFrame: Bool {
        return registrationService?.isLiveCameraFrame ?? false
    }
    
    /// Hard Guard: Single face, frame bounds, minimum size, angles, landmarks verified.
    public var isFaceValid: Bool {
        return registrationService?.isFaceValid ?? false
    }
    
    /// Hard Guard: Active biological liveness challenge verified (static photo rejected).
    public var isLivenessPassed: Bool {
        return registrationService?.isLivenessPassed ?? false
    }
    
    /// Hard Guard: Face settled stably in front of camera across consecutive live frames.
    public var isStableFace: Bool {
        return registrationService?.isStableFace ?? false
    }
    
    /// Captures the validated live camera face frame.
    public func captureValidatedFace() -> (pixelBuffer: CVPixelBuffer, face: DetectedFace)? {
        return registrationService?.captureValidatedFace()
    }
    
    /// Generates FaceRecognitionId from the current validated live camera face.
    public func generateFaceRecognitionId(completion: @escaping (Result<FaceRegistrationResult, FaceError>) -> Void) {
        guard let validated = captureValidatedFace() else {
            completion(.failure(.faceQualityFailed(reason: "No stable validated live face frame available.")))
            return
        }
        registrationService?.generateFaceRecognitionId(from: validated.pixelBuffer, face: validated.face, completion: completion)
    }
    
    /// Captures the validated live face frame and finishes registration.
    public func startCaptureOfValidatedFace(completion: ((Result<FaceRegistrationResult, FaceError>) -> Void)? = nil) {
        registrationService?.startCaptureOfValidatedFace(completion: completion)
    }
    
    // MARK: - Data Management & Queries
    
    /// Checks if a face biometric profile is already registered for this user ID.
    public func isUserRegistered(userId: String) -> Bool {
        storage.getFace(for: userId) != nil
    }
    
    /// Retrieves registered profile for a user ID.
    public func getRegisteredFace(for userId: String) -> RegisteredFace? {
        storage.getFace(for: userId)
    }
    
    /// Retrieves all registered face profiles.
    public func getAllRegisteredFaces() -> [RegisteredFace] {
        storage.getAllFaces()
    }
    
    /// Deletes registered face profile for a user ID.
    @discardableResult
    public func deleteRegistration(for userId: String) -> Bool {
        storage.deleteFace(for: userId)
    }
    
    /// Clears all registered face profiles from local storage.
    public func clearAllRegistrations() {
        storage.clearAll()
    }
}

// MARK: - FaceRegistrationServiceDelegate

extension FaceManager: FaceRegistrationServiceDelegate {
    public func registrationService(_ service: FaceRegistrationService, didUpdateQuality assessment: FaceQualityAssessment) {
        activeRegistrationDelegate?.faceRegistration(didUpdateQuality: assessment)
    }
    
    public func registrationService(_ service: FaceRegistrationService, didCaptureFrame current: Int, total: Int) {
        activeRegistrationDelegate?.faceRegistration(didCaptureFrame: current, total: total)
    }
    
    public func registrationService(_ service: FaceRegistrationService, didCompleteRegistration result: FaceRegistrationResult) {
        activeRegistrationDelegate?.faceRegistration(didSucceedWith: result)
    }
    
    public func registrationService(_ service: FaceRegistrationService, didFailWithError error: FaceError) {
        activeRegistrationDelegate?.faceRegistration(didFailWith: error)
    }
}

// MARK: - FaceVerificationServiceDelegate

extension FaceManager: FaceVerificationServiceDelegate {
    public func verificationService(_ service: FaceVerificationService, didUpdateQuality assessment: FaceQualityAssessment) {
        activeVerificationDelegate?.faceVerification(didUpdateQuality: assessment)
    }
    
    public func verificationService(_ service: FaceVerificationService, didCaptureFrame current: Int, total: Int) {
        activeVerificationDelegate?.faceVerification(didCaptureFrame: current, total: total)
    }
    
    public func verificationService(_ service: FaceVerificationService, didCompleteVerification result: FaceVerificationResult) {
        activeVerificationDelegate?.faceVerification(didCompleteWith: result)
    }
    
    public func verificationService(_ service: FaceVerificationService, didFailWithError error: FaceError) {
        activeVerificationDelegate?.faceVerification(didFailWith: error)
    }
}
