//
//  FaceStabilityTracker.swift
//  Nimbus
//
//  Real-time consecutive frame stability and liveness-like validator.
//  Ensures that a detected face is sustained steadily across multiple
//  consecutive frames before enabling capture or biometric registration.
//

import UIKit

public final class FaceStabilityTracker {
    
    // MARK: - Configuration
    
    public var requiredConsecutiveFrames: Int
    public var maxCenterDelta: CGFloat
    public var maxAngleDelta: CGFloat
    public var maxTimeIntervalBetweenFrames: TimeInterval
    
    // MARK: - State
    
    private var consecutiveValidCount: Int = 0
    private var previousFace: DetectedFace?
    private var lastValidTimestamp: TimeInterval = 0
    
    // MARK: - Initializer
    
    public init(
        requiredConsecutiveFrames: Int = 5,
        maxCenterDelta: CGFloat = 0.06,
        maxAngleDelta: CGFloat = 6.0,
        maxTimeIntervalBetweenFrames: TimeInterval = 0.4
    ) {
        self.requiredConsecutiveFrames = requiredConsecutiveFrames
        self.maxCenterDelta = maxCenterDelta
        self.maxAngleDelta = maxAngleDelta
        self.maxTimeIntervalBetweenFrames = maxTimeIntervalBetweenFrames
    }
    
    // MARK: - Update & Stability Check
    
    /// Updates the tracker with the latest frame assessment.
    /// Returns true if the face has satisfied the consecutive stability requirement.
    @discardableResult
    public func update(with assessment: FaceQualityAssessment, timestamp: TimeInterval = Date().timeIntervalSince1970) -> Bool {
        guard assessment.isValid, let face = assessment.detectedFace else {
            reset()
            return false
        }
        
        // Reset if time between frames is too large (e.g. video pipeline stuttered)
        if lastValidTimestamp > 0 && (timestamp - lastValidTimestamp) > maxTimeIntervalBetweenFrames {
            reset()
        }
        
        if let prev = previousFace {
            // Check tracking ID if both faces have one
            if let currentTrackId = face.trackingId, let prevTrackId = prev.trackingId, currentTrackId != prevTrackId {
                // Different face entered frame
                reset()
            }
            
            // Check delta between consecutive frames
            let centerDelta = hypot(
                face.normalizedBoundingBox.midX - prev.normalizedBoundingBox.midX,
                face.normalizedBoundingBox.midY - prev.normalizedBoundingBox.midY
            )
            let yawDelta = abs(face.yawAngle - prev.yawAngle)
            let pitchDelta = abs(face.pitchAngle - prev.pitchAngle)
            let rollDelta = abs(face.rollAngle - prev.rollAngle)
            
            // If movement between frames is excessive, restart stability count
            if centerDelta > maxCenterDelta || yawDelta > maxAngleDelta || pitchDelta > maxAngleDelta || rollDelta > maxAngleDelta {
                consecutiveValidCount = 1
                previousFace = face
                lastValidTimestamp = timestamp
                return false
            }
        }
        
        consecutiveValidCount += 1
        previousFace = face
        lastValidTimestamp = timestamp
        
        return isFaceStable()
    }
    
    /// Returns true if the face has achieved the required consecutive stable frames.
    public func isFaceStable() -> Bool {
        return consecutiveValidCount >= requiredConsecutiveFrames
    }
    
    public var currentStableCount: Int {
        return consecutiveValidCount
    }
    
    public func reset() {
        consecutiveValidCount = 0
        previousFace = nil
        lastValidTimestamp = 0
    }
}
