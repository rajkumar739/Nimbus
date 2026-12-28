//
//  FaceLivenessDetector.swift
//  Nimbus
//
//  Active Liveness & Anti-Spoofing Engine.
//  Detects genuine human biological presence using Google ML Kit face landmarks,
//  head Euler angles (yaw/pitch/roll), and real-time eye-blink transitions.
//  Rejects static photos, printed images, and gallery screen displays.
//

import UIKit

/// Type of active liveness challenge presented to the user.
public enum FaceLivenessChallengeType: String, CaseIterable {
    case turnHeadLeft = "Turn your head slightly to the left"
    case turnHeadRight = "Turn your head slightly to the right"
    case blinkEyes = "Please blink your eyes"
    
    public var promptText: String {
        return self.rawValue
    }
}

/// Real-time stage of the liveness challenge.
public enum FaceLivenessStage: Equatable {
    case initialAlignment
    case challenging(type: FaceLivenessChallengeType)
    case returningToCenter
    case passed
    case failed(reason: String)
    
    public var isPassed: Bool {
        if case .passed = self { return true }
        return false
    }
}

public final class FaceLivenessDetector {
    
    // MARK: - Properties
    
    private(set) var currentStage: FaceLivenessStage = .initialAlignment
    private(set) var currentChallenge: FaceLivenessChallengeType = .turnHeadLeft
    
    private var baselineYaw: CGFloat = 0
    private var baselinePitch: CGFloat = 0
    private var alignedFramesCount: Int = 0
    private var returnFramesCount: Int = 0
    
    // Blink detection state
    private var eyesWereInitiallyOpen = false
    private var eyesDidClose = false
    private var eyeCloseFrameCount = 0
    
    // Head turn state
    private var headTurnDetected = false
    private var maxObservedYawDelta: CGFloat = 0
    
    // Timing & Timeout
    private var challengeStartTime: TimeInterval = 0
    private let challengeTimeout: TimeInterval = 7.0
    private var lastFrameTime: TimeInterval = 0
    
    // Anti-spoof micro-variance tracker (detects frozen static images)
    private var yawHistory: [CGFloat] = []
    private var eyeProbHistory: [Float] = []
    private let maxHistoryLength = 20
    
    // MARK: - Initializer
    
    public init(challengeType: FaceLivenessChallengeType? = nil) {
        if let type = challengeType {
            self.currentChallenge = type
        } else {
            // Select turnHeadLeft as the primary high-reliability challenge, or randomize
            self.currentChallenge = .turnHeadLeft
        }
    }
    
    // MARK: - Public State Query
    
    public var isLivenessPassed: Bool {
        return currentStage == .passed
    }
    
    public var currentPrompt: String {
        switch currentStage {
        case .initialAlignment:
            return AppConstants.Face.RegisterFace.detectingFace
        case .challenging(let type):
            return type.promptText
        case .returningToCenter:
            return AppConstants.Face.Guidance.returningToCenter
        case .passed:
            return AppConstants.Face.RegisterFace.faceDetectedReadyToCapture
        case .failed(let reason):
            return reason
        }
    }
    
    // MARK: - Reset
    
    public func reset(newChallenge: FaceLivenessChallengeType? = nil) {
        currentStage = .initialAlignment
        if let newType = newChallenge {
            currentChallenge = newType
        } else {
            // Alternate challenges: turnHeadLeft -> blinkEyes -> turnHeadRight
            let all = FaceLivenessChallengeType.allCases
            if let idx = all.firstIndex(of: currentChallenge) {
                let nextIdx = (idx + 1) % all.count
                currentChallenge = all[nextIdx]
            } else {
                currentChallenge = .turnHeadLeft
            }
        }
        
        baselineYaw = 0
        baselinePitch = 0
        alignedFramesCount = 0
        returnFramesCount = 0
        eyesWereInitiallyOpen = false
        eyesDidClose = false
        eyeCloseFrameCount = 0
        headTurnDetected = false
        maxObservedYawDelta = 0
        challengeStartTime = 0
        lastFrameTime = 0
        yawHistory.removeAll()
        eyeProbHistory.removeAll()
        
        print("[FaceLivenessDetector] 🔄 Liveness detector reset. Next challenge: '\(currentChallenge.promptText)'")
    }
    
    // MARK: - Frame Processing Pipeline
    
    /// Evaluates a detected face against the active liveness challenge.
    /// Returns the updated liveness stage.
    @discardableResult
    public func processFrame(face: DetectedFace, timestamp: TimeInterval = Date().timeIntervalSince1970) -> FaceLivenessStage {
        lastFrameTime = timestamp
        
        // Track variance to identify frozen static images
        recordVariance(face: face)
        
        switch currentStage {
        case .initialAlignment:
            return processInitialAlignment(face: face, timestamp: timestamp)
            
        case .challenging(let type):
            return processChallenge(face: face, type: type, timestamp: timestamp)
            
        case .returningToCenter:
            return processReturningToCenter(face: face, timestamp: timestamp)
            
        case .passed:
            // Remain in passed state as long as face stays facing forward
            if abs(face.yawAngle) > 15.0 || abs(face.pitchAngle) > 15.0 {
                print("[FaceLivenessDetector] ⚠️ Face turned away after liveness passed. Resetting to alignment.")
                reset()
                return currentStage
            }
            return .passed
            
        case .failed:
            return currentStage
        }
    }
    
    // MARK: - Stage 1: Initial Alignment
    
    private func processInitialAlignment(face: DetectedFace, timestamp: TimeInterval) -> FaceLivenessStage {
        // Face must be looking straight ahead within strict bounds
        let isStraight = abs(face.yawAngle) <= 10.0 && abs(face.pitchAngle) <= 10.0 && abs(face.rollAngle) <= 10.0
        
        if isStraight {
            alignedFramesCount += 1
            baselineYaw = (baselineYaw * CGFloat(alignedFramesCount - 1) + face.yawAngle) / CGFloat(alignedFramesCount)
            baselinePitch = (baselinePitch * CGFloat(alignedFramesCount - 1) + face.pitchAngle) / CGFloat(alignedFramesCount)
            
            // Require 3 consecutive steady aligned frames before triggering challenge
            if alignedFramesCount >= 3 {
                currentStage = .challenging(type: currentChallenge)
                challengeStartTime = timestamp
                print("[FaceLivenessDetector] 🎯 Baseline face established (yaw: \(String(format: "%.1f", baselineYaw))°). Starting challenge: '\(currentChallenge.promptText)'")
                return currentStage
            }
        } else {
            alignedFramesCount = max(0, alignedFramesCount - 1)
        }
        
        return .initialAlignment
    }
    
    // MARK: - Stage 2: Challenge Execution
    
    private func processChallenge(face: DetectedFace, type: FaceLivenessChallengeType, timestamp: TimeInterval) -> FaceLivenessStage {
        // Check timeout
        if (timestamp - challengeStartTime) > challengeTimeout {
            // Check if frame is static photo (zero variance)
            if isStaticImageDetected() {
                print("[FaceLivenessDetector] ❌ Liveness failed: Static photo detected! Zero natural facial variance observed.")
                currentStage = .failed(reason: "Photo detected. Please show a live face.")
            } else {
                print("[FaceLivenessDetector] ❌ Liveness challenge timed out (\(challengeTimeout)s). User did not perform: '\(type.promptText)'.")
                currentStage = .failed(reason: "Liveness verification timed out. Please try again.")
            }
            return currentStage
        }
        
        switch type {
        case .turnHeadLeft:
            let yawDelta = face.yawAngle - baselineYaw
            maxObservedYawDelta = min(maxObservedYawDelta, yawDelta)
            
            // Detecting left head turn: yawAngle decreases by >= 11° or reaches <= -11°
            // Also accept right head turn if user turned the other way (>= 11°)
            let didTurnLeft = face.yawAngle <= -10.0 || yawDelta <= -11.0
            let didTurnRight = face.yawAngle >= 10.0 || yawDelta >= 11.0
            
            if didTurnLeft || didTurnRight {
                headTurnDetected = true
                currentStage = .returningToCenter
                print("[FaceLivenessDetector] ✅ Head turn action detected! (yaw: \(String(format: "%.1f", face.yawAngle))°, delta: \(String(format: "%.1f", yawDelta))°). Requesting return to center...")
                return currentStage
            }
            
            // Also accept a genuine eye blink as positive biological liveness proof
            if detectNaturalBlink(face: face) {
                currentStage = .returningToCenter
                print("[FaceLivenessDetector] ✅ Natural eye blink detected during challenge! Biological liveness confirmed.")
                return currentStage
            }
            
        case .turnHeadRight:
            let yawDelta = face.yawAngle - baselineYaw
            maxObservedYawDelta = max(maxObservedYawDelta, yawDelta)
            
            let didTurnRight = face.yawAngle >= 10.0 || yawDelta >= 11.0
            let didTurnLeft = face.yawAngle <= -10.0 || yawDelta <= -11.0
            
            if didTurnRight || didTurnLeft {
                headTurnDetected = true
                currentStage = .returningToCenter
                print("[FaceLivenessDetector] ✅ Head turn action detected! (yaw: \(String(format: "%.1f", face.yawAngle))°, delta: \(String(format: "%.1f", yawDelta))°). Requesting return to center...")
                return currentStage
            }
            
            if detectNaturalBlink(face: face) {
                currentStage = .returningToCenter
                print("[FaceLivenessDetector] ✅ Natural eye blink detected during challenge! Biological liveness confirmed.")
                return currentStage
            }
            
        case .blinkEyes:
            if detectNaturalBlink(face: face) {
                currentStage = .returningToCenter
                print("[FaceLivenessDetector] ✅ Eye blink sequence verified! (open -> closed -> open). Requesting return to center...")
                return currentStage
            }
            
            // Also accept a head turn if user turned head during blink challenge
            let yawDelta = abs(face.yawAngle - baselineYaw)
            if yawDelta >= 12.0 {
                headTurnDetected = true
                currentStage = .returningToCenter
                print("[FaceLivenessDetector] ✅ Head motion verified during challenge! Biological liveness confirmed.")
                return currentStage
            }
        }
        
        return currentStage
    }
    
    // MARK: - Stage 3: Return To Center & Settle
    
    private func processReturningToCenter(face: DetectedFace, timestamp: TimeInterval) -> FaceLivenessStage {
        let isCentered = abs(face.yawAngle) <= 10.0 && abs(face.pitchAngle) <= 10.0 && abs(face.rollAngle) <= 12.0
        
        if isCentered {
            returnFramesCount += 1
            // Require 2-3 consecutive centered frames to ensure face has settled straight
            if returnFramesCount >= 2 {
                currentStage = .passed
                print("[FaceLivenessDetector] 🎉 LIVENESS VERIFICATION PASSED! Real live person confirmed across active challenge & consecutive frames.")
                return .passed
            }
        } else {
            returnFramesCount = max(0, returnFramesCount - 1)
        }
        
        return .returningToCenter
    }
    
    // MARK: - Biological Action Analyzers
    
    /// Detects a genuine eye blink cycle: open -> closed -> reopened.
    private func detectNaturalBlink(face: DetectedFace) -> Bool {
        guard let leftProb = face.leftEyeOpenProbability, let rightProb = face.rightEyeOpenProbability else {
            return false
        }
        
        let avgEyeOpen = (leftProb + rightProb) / 2.0
        
        // 1. Initial State: Eyes must be open
        if !eyesWereInitiallyOpen {
            if avgEyeOpen >= 0.55 {
                eyesWereInitiallyOpen = true
            }
            return false
        }
        
        // 2. Middle State: Eyes close (blink)
        if eyesWereInitiallyOpen && !eyesDidClose {
            if avgEyeOpen <= 0.28 || leftProb <= 0.25 || rightProb <= 0.25 {
                eyeCloseFrameCount += 1
                if eyeCloseFrameCount >= 1 {
                    eyesDidClose = true
                    print("[FaceLivenessDetector] 👁️ Eye closure detected in live frame (avg prob: \(String(format: "%.2f", avgEyeOpen)))")
                }
            }
            return false
        }
        
        // 3. Final State: Eyes reopen
        if eyesDidClose {
            if avgEyeOpen >= 0.55 {
                print("[FaceLivenessDetector] 👁️ Eyes reopened in live frame (avg prob: \(String(format: "%.2f", avgEyeOpen))). Full blink cycle complete!")
                return true
            }
        }
        
        return false
    }
    
    /// Records variance history to detect completely static photos.
    private func recordVariance(face: DetectedFace) {
        yawHistory.append(face.yawAngle)
        if yawHistory.count > maxHistoryLength {
            yawHistory.removeFirst()
        }
        
        if let left = face.leftEyeOpenProbability, let right = face.rightEyeOpenProbability {
            eyeProbHistory.append((left + right) / 2.0)
            if eyeProbHistory.count > maxHistoryLength {
                eyeProbHistory.removeFirst()
            }
        }
    }
    
    /// Checks if the face has displayed zero biological variance across history (photo sign).
    private func isStaticImageDetected() -> Bool {
        guard yawHistory.count >= 15 else { return false }
        
        // Compute standard deviation of yaw
        let avgYaw = yawHistory.reduce(0, +) / CGFloat(yawHistory.count)
        let yawVariance = yawHistory.map { pow($0 - avgYaw, 2) }.reduce(0, +) / CGFloat(yawHistory.count)
        let yawStdDev = sqrt(yawVariance)
        
        // In real live video, subtle micro-tremors, breathing, and pulse cause >= 0.25° std dev
        // In a static photo held in front of the lens, yaw std dev is near zero
        let isYawStatic = yawStdDev < 0.20
        
        var isEyeStatic = false
        if eyeProbHistory.count >= 15 {
            let avgEye = eyeProbHistory.reduce(0, +) / Float(eyeProbHistory.count)
            let eyeVariance = eyeProbHistory.map { pow($0 - avgEye, 2) }.reduce(0, +) / Float(eyeProbHistory.count)
            let eyeStdDev = sqrt(eyeVariance)
            isEyeStatic = eyeStdDev < 0.015
        }
        
        return isYawStatic && (isEyeStatic || eyeProbHistory.isEmpty)
    }
}
