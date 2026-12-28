//
//  FaceConfiguration.swift
//  Nimbus
//
//  Production-ready configuration parameters for Face Detection,
//  Quality Checks, Multi-frame Embedding, and Verification.
//

import Foundation
import AVFoundation

/// Centralized configuration for all face operations.
public struct FaceConfiguration {
    
    // MARK: - Quality Thresholds
    
    /// Minimum face bounding box size relative to the target ROI/oval (0.0 to 1.0).
    public var minFaceSizeRatio: CGFloat
    
    /// Maximum face bounding box size relative to the target ROI/oval (0.0 to 1.0).
    public var maxFaceSizeRatio: CGFloat
    
    /// Maximum allowed head yaw (left/right rotation) in degrees.
    public var maxYawAngle: CGFloat
    
    /// Maximum allowed head pitch (up/down tilt) in degrees.
    public var maxPitchAngle: CGFloat
    
    /// Maximum allowed head roll (tilt to side) in degrees.
    public var maxRollAngle: CGFloat
    
    /// Minimum eye open probability (0.0 to 1.0) when classification is supported.
    public var minEyeOpenProbability: Float
    
    /// Maximum allowed normalized center offset from target oval (0.0 to 1.0).
    public var centerToleranceRatio: CGFloat
    
    // MARK: - Multi-Frame Capture
    
    /// Number of valid consecutive high-quality frames needed before creating the final face embedding.
    public var requiredConsecutiveFrames: Int
    
    /// Minimum time interval in seconds between captured frames to ensure sample variety.
    public var minimumFrameInterval: TimeInterval
    
    /// Total timeout in seconds for completing the capture process before returning a timeout error.
    public var captureTimeout: TimeInterval
    
    // MARK: - Matching & Duplicate Thresholds
    
    /// Minimum cosine similarity (0.0 to 1.0) required to consider two faces a match during verification.
    public var verificationSimilarityThreshold: Float
    
    /// Minimum cosine similarity (0.0 to 1.0) required to flag and reject a duplicate face during registration.
    public var duplicateRejectionThreshold: Float
    
    // MARK: - Camera & Model Configuration
    
    /// Preferred camera hardware position (default: .front).
    public var cameraPosition: AVCaptureDevice.Position
    
    /// Capture session quality preset.
    public var sessionPreset: AVCaptureSession.Preset
    
    /// Expected embedding dimension (typically 128 or 512).
    public var embeddingDimension: Int
    
    /// Whether to require both eyes and mouth landmarks to be present.
    public var requireLandmarks: Bool
    
    /// If true, uses Apple's native Vision framework directly instead of Google ML Kit.
    public var preferAppleVision: Bool
    
    // MARK: - Initializer with Defaults
    
    public init(
        minFaceSizeRatio: CGFloat = 0.20,
        maxFaceSizeRatio: CGFloat = 0.85,
        maxYawAngle: CGFloat = 15.0,
        maxPitchAngle: CGFloat = 15.0,
        maxRollAngle: CGFloat = 15.0,
        minEyeOpenProbability: Float = 0.35,
        centerToleranceRatio: CGFloat = 0.18,
        requiredConsecutiveFrames: Int = 5,
        minimumFrameInterval: TimeInterval = 0.05,
        captureTimeout: TimeInterval = 30.0,
        verificationSimilarityThreshold: Float = 0.75,
        duplicateRejectionThreshold: Float = 0.85,
        cameraPosition: AVCaptureDevice.Position = .front,
        sessionPreset: AVCaptureSession.Preset = .vga640x480,
        embeddingDimension: Int = 128,
        requireLandmarks: Bool = true,
        preferAppleVision: Bool = false
    ) {
        self.minFaceSizeRatio = minFaceSizeRatio
        self.maxFaceSizeRatio = maxFaceSizeRatio
        self.maxYawAngle = maxYawAngle
        self.maxPitchAngle = maxPitchAngle
        self.maxRollAngle = maxRollAngle
        self.minEyeOpenProbability = minEyeOpenProbability
        self.centerToleranceRatio = centerToleranceRatio
        self.requiredConsecutiveFrames = requiredConsecutiveFrames
        self.minimumFrameInterval = minimumFrameInterval
        self.captureTimeout = captureTimeout
        self.verificationSimilarityThreshold = verificationSimilarityThreshold
        self.duplicateRejectionThreshold = duplicateRejectionThreshold
        self.cameraPosition = cameraPosition
        self.sessionPreset = sessionPreset
        self.embeddingDimension = embeddingDimension
        self.requireLandmarks = requireLandmarks
        self.preferAppleVision = preferAppleVision
    }
    
    /// Standard production configuration preset (Optimized for real-time validation & liveness).
    public static let `default` = FaceConfiguration()
    
    /// Fast preset tuned for real-time camera streaming with strict validation.
    public static let fast = FaceConfiguration(
        minFaceSizeRatio: 0.20,
        maxFaceSizeRatio: 0.85,
        maxYawAngle: 15.0,
        maxPitchAngle: 15.0,
        maxRollAngle: 15.0,
        minEyeOpenProbability: 0.35,
        centerToleranceRatio: 0.18,
        requiredConsecutiveFrames: 5,
        minimumFrameInterval: 0.05,
        captureTimeout: 30.0,
        verificationSimilarityThreshold: 0.75,
        duplicateRejectionThreshold: 0.85,
        cameraPosition: .front,
        sessionPreset: .vga640x480,
        embeddingDimension: 128,
        requireLandmarks: true,
        preferAppleVision: false
    )
    
    /// Stricter preset for high-security environments.
    public static let strict = FaceConfiguration(
        minFaceSizeRatio: 0.25,
        maxFaceSizeRatio: 0.75,
        maxYawAngle: 10.0,
        maxPitchAngle: 10.0,
        maxRollAngle: 10.0,
        minEyeOpenProbability: 0.50,
        centerToleranceRatio: 0.15,
        requiredConsecutiveFrames: 6,
        verificationSimilarityThreshold: 0.82,
        duplicateRejectionThreshold: 0.85,
        requireLandmarks: true
    )
}

