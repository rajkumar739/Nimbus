//
//  FaceResult.swift
//  Nimbus
//
//  Domain models and result types for Face Detection,
//  Quality Assessment, Registration, and Verification.
//

import UIKit

// MARK: - Face Landmark Types

public enum FaceLandmarkType: String, Codable {
    case leftEye
    case rightEye
    case noseBase
    case mouthLeft
    case mouthRight
    case mouthBottom
}

// MARK: - Detected Face Model

/// Represents a face detected in a live camera frame.
public struct DetectedFace {
    public let id: UUID
    /// Persistent tracking identifier from ML Kit if tracking is active across frames.
    public let trackingId: Int?
    /// Bounding box normalized in [0, 1] relative to the camera frame.
    public let normalizedBoundingBox: CGRect
    /// Original frame pixel dimensions.
    public let frameSize: CGSize
    
    /// Head yaw (rotation left/right around Y axis in degrees).
    public let yawAngle: CGFloat
    /// Head pitch (tilt up/down around X axis in degrees).
    public let pitchAngle: CGFloat
    /// Head roll (tilt to side around Z axis in degrees).
    public let rollAngle: CGFloat
    
    /// Probability that left eye is open (0.0 ... 1.0).
    public let leftEyeOpenProbability: Float?
    /// Probability that right eye is open (0.0 ... 1.0).
    public let rightEyeOpenProbability: Float?
    /// Probability that user is smiling (0.0 ... 1.0).
    public let smilingProbability: Float?
    
    /// Normalized landmark coordinates [0, 1].
    public let landmarks: [FaceLandmarkType: CGPoint]
    
    public init(
        id: UUID = UUID(),
        trackingId: Int? = nil,
        normalizedBoundingBox: CGRect,
        frameSize: CGSize,
        yawAngle: CGFloat = 0,
        pitchAngle: CGFloat = 0,
        rollAngle: CGFloat = 0,
        leftEyeOpenProbability: Float? = nil,
        rightEyeOpenProbability: Float? = nil,
        smilingProbability: Float? = nil,
        landmarks: [FaceLandmarkType: CGPoint] = [:]
    ) {
        self.id = id
        self.trackingId = trackingId
        self.normalizedBoundingBox = normalizedBoundingBox
        self.frameSize = frameSize
        self.yawAngle = yawAngle
        self.pitchAngle = pitchAngle
        self.rollAngle = rollAngle
        self.leftEyeOpenProbability = leftEyeOpenProbability
        self.rightEyeOpenProbability = rightEyeOpenProbability
        self.smilingProbability = smilingProbability
        self.landmarks = landmarks
    }
    
    /// Converts normalized bounding box into target view coordinate space.
    public func rectInView(bounds: CGRect) -> CGRect {
        CGRect(
            x: normalizedBoundingBox.origin.x * bounds.width,
            y: normalizedBoundingBox.origin.y * bounds.height,
            width: normalizedBoundingBox.width * bounds.width,
            height: normalizedBoundingBox.height * bounds.height
        )
    }
}

// MARK: - Quality Status & Assessment

public enum FaceQualityStatus: Equatable {
    case valid
    case detecting
    case unstable
    case livenessChallenge(prompt: String)
    case livenessReturningToCenter
    case staticPhotoRejected
    case noFace
    case multipleFaces(count: Int)
    case notWithinFrame
    case tooFar(ratio: CGFloat)
    case tooClose(ratio: CGFloat)
    case notCentered(dx: CGFloat, dy: CGFloat)
    case lookStraight(yaw: CGFloat, pitch: CGFloat, roll: CGFloat)
    case eyesClosed
    case missingLandmarks
    
    public var isSatisfied: Bool {
        if case .valid = self { return true }
        return false
    }
    
    /// Actionable user guidance message for on-screen prompt pill.
    public var userGuidanceMessage: String {
        switch self {
        case .valid:
            return AppConstants.Face.RegisterFace.faceDetectedReadyToCapture
        case .detecting, .unstable:
            return AppConstants.Face.RegisterFace.detectingFace
        case .livenessChallenge(let prompt):
            return prompt
        case .livenessReturningToCenter:
            return AppConstants.Face.Guidance.returningToCenter
        case .staticPhotoRejected:
            return AppConstants.Face.Guidance.staticPhotoRejected
        case .noFace:
            return AppConstants.Face.Guidance.placeFaceInFrame
        case .multipleFaces(let count):
            return AppConstants.Face.Guidance.multipleFaces(count: count)
        case .notWithinFrame:
            return AppConstants.Face.Guidance.notWithinFrame
        case .tooFar:
            return AppConstants.Face.Guidance.moveCloser
        case .tooClose:
            return AppConstants.Face.Guidance.moveBack
        case .notCentered:
            return AppConstants.Face.Guidance.centerFace
        case .lookStraight:
            return AppConstants.Face.Guidance.lookStraight
        case .eyesClosed:
            return AppConstants.Face.Guidance.openEyes
        case .missingLandmarks:
            return AppConstants.Face.Guidance.missingLandmarks
        }
    }
    
    /// Color associated with this quality state for UI feedback.
    public var feedbackColor: UIColor {
        switch self {
        case .valid:
            return AppColors.feedbackSuccess
        case .detecting, .unstable, .livenessChallenge, .livenessReturningToCenter:
            return AppColors.feedbackInfo
        case .noFace, .notCentered, .tooFar, .tooClose, .lookStraight, .notWithinFrame:
            return AppColors.feedbackWarning
        case .multipleFaces, .eyesClosed, .missingLandmarks, .staticPhotoRejected:
            return AppColors.feedbackError
        }
    }
}

public struct FaceQualityAssessment {
    public let status: FaceQualityStatus
    public let qualityScore: Float // 0.0 to 1.0
    public let detectedFace: DetectedFace?
    
    public init(status: FaceQualityStatus, qualityScore: Float, detectedFace: DetectedFace? = nil) {
        self.status = status
        self.qualityScore = qualityScore
        self.detectedFace = detectedFace
    }
    
    public var isValid: Bool {
        status.isSatisfied
    }
}

// MARK: - Stored Registered Face Model

public struct RegisteredFace: Codable, Equatable {
    public let userId: String
    public let userName: String
    public let embedding: [Float]
    public let registeredAt: Date
    public let thumbnailBase64: String?
    public let metadata: [String: String]
    
    public init(
        userId: String,
        userName: String,
        embedding: [Float],
        registeredAt: Date = Date(),
        thumbnailBase64: String? = nil,
        metadata: [String: String] = [:]
    ) {
        self.userId = userId
        self.userName = userName
        self.embedding = embedding
        self.registeredAt = registeredAt
        self.thumbnailBase64 = thumbnailBase64
        self.metadata = metadata
    }
}

// MARK: - Registration Result

public struct FaceRegistrationResult {
    public let userId: String
    public let userName: String
    public let faceRecognitionId: String
    public let registeredFace: RegisteredFace
    public let capturedFramesCount: Int
    public let averageQualityScore: Float
    public let registrationDate: Date
    
    public init(
        userId: String,
        userName: String,
        faceRecognitionId: String = UUID().uuidString,
        registeredFace: RegisteredFace,
        capturedFramesCount: Int,
        averageQualityScore: Float,
        registrationDate: Date = Date()
    ) {
        self.userId = userId
        self.userName = userName
        self.faceRecognitionId = faceRecognitionId
        self.registeredFace = registeredFace
        self.capturedFramesCount = capturedFramesCount
        self.averageQualityScore = averageQualityScore
        self.registrationDate = registrationDate
    }
}

// MARK: - Verification Result

public struct FaceVerificationResult {
    public let isMatch: Bool
    public let similarity: Float
    public let threshold: Float
    public let targetUserId: String
    public let matchedFace: RegisteredFace?
    public let timestamp: Date
    
    public init(
        isMatch: Bool,
        similarity: Float,
        threshold: Float,
        targetUserId: String,
        matchedFace: RegisteredFace?,
        timestamp: Date = Date()
    ) {
        self.isMatch = isMatch
        self.similarity = similarity
        self.threshold = threshold
        self.targetUserId = targetUserId
        self.matchedFace = matchedFace
        self.timestamp = timestamp
    }
    
    /// Human-friendly percentage string (e.g. "89.4%")
    public var similarityPercentageString: String {
        String(format: "%.1f%%", similarity * 100)
    }
}
