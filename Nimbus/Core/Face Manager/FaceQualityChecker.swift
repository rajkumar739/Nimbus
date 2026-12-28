//
//  FaceQualityChecker.swift
//  Nimbus
//
//  Strict, production-grade quality evaluator for face size, frame containment,
//  centering, head pose angles (yaw/pitch/roll), landmarks, and single-face enforcement.
//

import UIKit

public protocol FaceQualityCheckerProtocol {
    /// Evaluates detected faces against quality criteria and returns an assessment.
    func evaluate(
        faces: [DetectedFace],
        targetROI: CGRect?
    ) -> FaceQualityAssessment
    
    /// Validates a single detected face against all quality criteria (size, bounds, center, angles, landmarks, eyes).
    func validateDetectedFace(
        _ face: DetectedFace,
        targetROI: CGRect?,
        isChallengingLiveness: Bool
    ) -> FaceQualityAssessment
    
    /// Checks if the face bounding box is fully contained within the camera frame (not clipped at borders).
    func isFaceWithinFrame(_ face: DetectedFace) -> Bool
    
    /// Checks if the face bounding box is large enough and within distance thresholds.
    func isFaceLargeEnough(_ face: DetectedFace, targetROI: CGRect?) -> Bool
    
    /// Checks if the face bounding box is adequately centered within the target ROI oval/circle.
    func isFaceCentered(_ face: DetectedFace, targetROI: CGRect?) -> Bool
    
    /// Checks if head pose Euler angles (yaw, pitch, roll) are within strict tolerances.
    func isFaceAngleValid(_ face: DetectedFace) -> Bool
    
    /// Checks if required facial landmarks (eyes, nose, mouth) are detected.
    func hasRequiredLandmarks(_ face: DetectedFace) -> Bool
    
    /// Checks if user's eyes are open (when probability is available).
    func areEyesOpen(_ face: DetectedFace) -> Bool
}

public extension FaceQualityCheckerProtocol {
    func validateDetectedFace(_ face: DetectedFace, targetROI: CGRect? = nil) -> FaceQualityAssessment {
        return validateDetectedFace(face, targetROI: targetROI, isChallengingLiveness: false)
    }
}

public final class FaceQualityChecker: FaceQualityCheckerProtocol {
    
    // MARK: - Properties
    
    private let configuration: FaceConfiguration
    
    // MARK: - Initializer
    
    public init(configuration: FaceConfiguration = .default) {
        self.configuration = configuration
    }
    
    // MARK: - Face Quality Evaluation
    
    public func evaluate(
        faces: [DetectedFace],
        targetROI: CGRect? = nil
    ) -> FaceQualityAssessment {
        
        // 1. Strictly enforce single face rule
        if faces.isEmpty {
            print("[FaceValidation] ❌ Frame rejected: 0 faces detected.")
            return FaceQualityAssessment(status: .noFace, qualityScore: 0.0)
        }
        
        if faces.count > 1 {
            print("[FaceValidation] ❌ Frame rejected: Multiple faces detected (\(faces.count)). Registration requires exactly 1 face.")
            return FaceQualityAssessment(status: .multipleFaces(count: faces.count), qualityScore: 0.0)
        }
        
        guard let face = faces.first else {
            return FaceQualityAssessment(status: .noFace, qualityScore: 0.0)
        }
        
        return validateDetectedFace(face, targetROI: targetROI, isChallengingLiveness: false)
    }
    
    // MARK: - Individual Validation Methods
    
    public func validateDetectedFace(
        _ face: DetectedFace,
        targetROI: CGRect? = nil,
        isChallengingLiveness: Bool = false
    ) -> FaceQualityAssessment {
        let roi = targetROI ?? CGRect(x: 0.15, y: 0.15, width: 0.70, height: 0.70)
        let faceBox = face.normalizedBoundingBox
        
        // 1. Frame Containment Check (reject if partially cut off at frame border)
        if !isFaceWithinFrame(face) {
            print("[FaceValidation] ❌ Quality rejected: Face outside frame bounds (box: \(faceBox))")
            return FaceQualityAssessment(
                status: .notWithinFrame,
                qualityScore: 0.2,
                detectedFace: face
            )
        }
        
        // 2. Face Size Check (Bounding box area relative to ROI & minimum width/height)
        let faceArea = faceBox.width * faceBox.height
        let roiArea = roi.width * roi.height
        let sizeRatio = faceArea / roiArea
        
        if sizeRatio < configuration.minFaceSizeRatio || faceBox.width < 0.20 || faceBox.height < 0.20 {
            print("[FaceValidation] ❌ Quality rejected: Face too far / small (ratio: \(String(format: "%.2f", sizeRatio)), min: \(configuration.minFaceSizeRatio), width: \(String(format: "%.2f", faceBox.width)))")
            return FaceQualityAssessment(
                status: .tooFar(ratio: sizeRatio),
                qualityScore: Float(sizeRatio / configuration.minFaceSizeRatio) * 0.4,
                detectedFace: face
            )
        }
        
        if sizeRatio > configuration.maxFaceSizeRatio {
            print("[FaceValidation] ❌ Quality rejected: Face too close (ratio: \(String(format: "%.2f", sizeRatio)), max: \(configuration.maxFaceSizeRatio))")
            return FaceQualityAssessment(
                status: .tooClose(ratio: sizeRatio),
                qualityScore: 0.4,
                detectedFace: face
            )
        }
        
        // 3. Centering Check (Center of face box vs center of ROI)
        let faceCenter = CGPoint(x: faceBox.midX, y: faceBox.midY)
        let roiCenter = CGPoint(x: roi.midX, y: roi.midY)
        let dx = faceCenter.x - roiCenter.x
        let dy = faceCenter.y - roiCenter.y
        let centerOffset = hypot(dx, dy)
        let centerTolerance = isChallengingLiveness ? 0.35 : configuration.centerToleranceRatio
        
        if centerOffset > centerTolerance {
            print("[FaceValidation] ❌ Quality rejected: Face not centered (offset: \(String(format: "%.2f", centerOffset)), tolerance: \(centerTolerance))")
            return FaceQualityAssessment(
                status: .notCentered(dx: dx, dy: dy),
                qualityScore: max(0.0, 1.0 - Float(centerOffset * 3)),
                detectedFace: face
            )
        }
        
        // 4. Head Pose / Angle Check (Yaw, Pitch, Roll)
        let yaw = abs(face.yawAngle)
        let pitch = abs(face.pitchAngle)
        let roll = abs(face.rollAngle)
        let maxYaw = isChallengingLiveness ? 30.0 : configuration.maxYawAngle
        let maxPitch = isChallengingLiveness ? 25.0 : configuration.maxPitchAngle
        let maxRoll = isChallengingLiveness ? 25.0 : configuration.maxRollAngle
        
        if yaw > maxYaw || pitch > maxPitch || roll > maxRoll {
            print("[FaceValidation] ❌ Quality rejected: Angle out of bounds (yaw: \(String(format: "%.1f", face.yawAngle))°, pitch: \(String(format: "%.1f", face.pitchAngle))°, roll: \(String(format: "%.1f", face.rollAngle))°, maxYaw: \(maxYaw)°)")
            return FaceQualityAssessment(
                status: .lookStraight(yaw: face.yawAngle, pitch: face.pitchAngle, roll: face.rollAngle),
                qualityScore: 0.5,
                detectedFace: face
            )
        }
        
        // 5. Landmark Presence Check (Rejects non-face objects)
        if !hasRequiredLandmarks(face) {
            print("[FaceValidation] ❌ Quality rejected: Missing required human facial landmarks (not a genuine human face)")
            return FaceQualityAssessment(
                status: .missingLandmarks,
                qualityScore: 0.3,
                detectedFace: face
            )
        }
        
        // 6. Eye Openness Check (Allow closed eyes during active liveness blink challenge)
        if !isChallengingLiveness && !areEyesOpen(face) {
            print("[FaceValidation] ❌ Quality rejected: Eyes closed")
            return FaceQualityAssessment(status: .eyesClosed, qualityScore: 0.3, detectedFace: face)
        }
        
        // Compute overall quality score (0.0 ... 1.0)
        let anglePenalty = Float((yaw + pitch + roll) / (configuration.maxYawAngle + configuration.maxPitchAngle + configuration.maxRollAngle))
        let centerPenalty = Float(centerOffset / configuration.centerToleranceRatio)
        let computedScore = max(0.6, 1.0 - (anglePenalty * 0.2) - (centerPenalty * 0.2))
        
        return FaceQualityAssessment(
            status: .valid,
            qualityScore: min(1.0, computedScore),
            detectedFace: face
        )
    }
    
    public func isFaceWithinFrame(_ face: DetectedFace) -> Bool {
        let box = face.normalizedBoundingBox
        let minMargin: CGFloat = 0.03
        let maxMargin: CGFloat = 0.97
        return box.minX >= minMargin &&
               box.minY >= minMargin &&
               box.maxX <= maxMargin &&
               box.maxY <= maxMargin
    }
    
    public func isFaceLargeEnough(_ face: DetectedFace, targetROI: CGRect? = nil) -> Bool {
        let roi = targetROI ?? CGRect(x: 0.15, y: 0.15, width: 0.70, height: 0.70)
        let box = face.normalizedBoundingBox
        let faceArea = box.width * box.height
        let roiArea = roi.width * roi.height
        let sizeRatio = faceArea / roiArea
        
        let hasMinDimension = box.width >= 0.20 && box.height >= 0.20
        return hasMinDimension && sizeRatio >= configuration.minFaceSizeRatio && sizeRatio <= configuration.maxFaceSizeRatio
    }
    
    public func isFaceCentered(_ face: DetectedFace, targetROI: CGRect? = nil) -> Bool {
        let roi = targetROI ?? CGRect(x: 0.15, y: 0.15, width: 0.70, height: 0.70)
        let box = face.normalizedBoundingBox
        let faceCenter = CGPoint(x: box.midX, y: box.midY)
        let roiCenter = CGPoint(x: roi.midX, y: roi.midY)
        let dx = faceCenter.x - roiCenter.x
        let dy = faceCenter.y - roiCenter.y
        let centerOffset = hypot(dx, dy)
        return centerOffset <= configuration.centerToleranceRatio
    }
    
    public func isFaceAngleValid(_ face: DetectedFace) -> Bool {
        let yaw = abs(face.yawAngle)
        let pitch = abs(face.pitchAngle)
        let roll = abs(face.rollAngle)
        return yaw <= configuration.maxYawAngle &&
               pitch <= configuration.maxPitchAngle &&
               roll <= configuration.maxRollAngle
    }
    
    public func hasRequiredLandmarks(_ face: DetectedFace) -> Bool {
        guard configuration.requireLandmarks else { return true }
        guard !face.landmarks.isEmpty else { return false }
        
        let hasLeftEye = face.landmarks[.leftEye] != nil
        let hasRightEye = face.landmarks[.rightEye] != nil
        let hasNose = face.landmarks[.noseBase] != nil
        let hasMouth = face.landmarks[.mouthLeft] != nil || face.landmarks[.mouthRight] != nil || face.landmarks[.mouthBottom] != nil
        
        // Must contain at least one eye, nose base, and mouth
        return (hasLeftEye || hasRightEye) && hasNose && hasMouth
    }
    
    public func areEyesOpen(_ face: DetectedFace) -> Bool {
        if let leftProb = face.leftEyeOpenProbability, leftProb < configuration.minEyeOpenProbability {
            return false
        }
        if let rightProb = face.rightEyeOpenProbability, rightProb < configuration.minEyeOpenProbability {
            return false
        }
        return true
    }
}
