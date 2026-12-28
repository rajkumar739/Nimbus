//
//  FaceError.swift
//  Nimbus
//
//  Comprehensive typed errors for all Face operations.
//

import Foundation

/// Specific failure cases encountered during face registration, detection, or verification.
public enum FaceError: LocalizedError, Equatable {
    case cameraPermissionDenied
    case cameraSetupFailed(String)
    case cameraSessionInterrupted
    case noFaceDetected
    case multipleFacesDetected(count: Int)
    case faceQualityFailed(reason: String)
    case lookStraight
    case moveCloser
    case moveAway
    case centerFace
    case openEyes
    case duplicateFaceDetected(matchedUserId: String, similarity: Float)
    case faceNotRegistered(userId: String)
    case verificationFailed(similarity: Float, threshold: Float)
    case embeddingGenerationFailed(String)
    case storageFailed(String)
    case processTimeout
    case operationCancelled
    case modelNotFound(String)
    
    public var errorDescription: String? {
        switch self {
        case .cameraPermissionDenied:
            return "Camera permission is required to capture your face. Please allow camera access in Settings."
        case .cameraSetupFailed(let details):
            return "Failed to initialize camera: \(details)"
        case .cameraSessionInterrupted:
            return "Camera feed was interrupted."
        case .noFaceDetected:
            return "No face detected in the frame. Please look into the camera."
        case .multipleFacesDetected(let count):
            return "Multiple faces detected (\(count)). Only one face is allowed at a time."
        case .faceQualityFailed(let reason):
            return "Face quality check failed: \(reason)"
        case .lookStraight:
            return "Please look straight at the camera."
        case .moveCloser:
            return "Please move closer to the camera."
        case .moveAway:
            return "Please move slightly away from the camera."
        case .centerFace:
            return "Please center your face inside the guide oval."
        case .openEyes:
            return "Please open your eyes."
        case .duplicateFaceDetected(let matchedUserId, let similarity):
            let percent = Int(similarity * 100)
            return "This face is already registered to user ID: \(matchedUserId) (\(percent)% match). Duplicate registration is not permitted."
        case .faceNotRegistered(let userId):
            return "No face registration found for user ID: \(userId). Please register your face first."
        case .verificationFailed(let similarity, let threshold):
            let current = Int(similarity * 100)
            let req = Int(threshold * 100)
            return "Face verification failed. Match score (\(current)%) did not meet required threshold (\(req)%)."
        case .embeddingGenerationFailed(let details):
            return "Unable to generate face signature: \(details)"
        case .storageFailed(let details):
            return "Face data storage error: \(details)"
        case .processTimeout:
            return "Face capture timed out. Please try again in good lighting."
        case .operationCancelled:
            return "Operation was cancelled."
        case .modelNotFound(let name):
            return "Face recognition model '\(name)' could not be found."
        }
    }
}
