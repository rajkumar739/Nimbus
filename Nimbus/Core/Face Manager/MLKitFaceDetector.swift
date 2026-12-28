//
//  MLKitFaceDetector.swift
//  Nimbus
//
//  Face Detector implementation supporting Google ML Kit Face Detection
//  with landmarks, head pose (yaw/pitch/roll), and classification probabilities,
//  backed by native Vision detection for seamless fallback and compilation.
//

import UIKit
import AVFoundation
import Vision

#if canImport(MLKitFaceDetection)
import MLKitFaceDetection
import MLKitVision
#endif

/// Protocol defining the interface for real-time face detectors.
public protocol FaceDetectorProtocol: AnyObject {
    /// Detects faces asynchronously from a camera sample buffer.
    func detectFaces(
        in sampleBuffer: CMSampleBuffer,
        orientation: CGImagePropertyOrientation,
        completion: @escaping (Result<[DetectedFace], FaceError>) -> Void
    )
    
    /// Detects faces asynchronously from a raw pixel buffer.
    func detectFaces(
        in pixelBuffer: CVPixelBuffer,
        orientation: CGImagePropertyOrientation,
        completion: @escaping (Result<[DetectedFace], FaceError>) -> Void
    )
}

/// Google ML Kit Face Detector with fallback to Apple Vision if ML Kit CocoaPod/SPM is not linked.
public final class MLKitFaceDetector: FaceDetectorProtocol {
    
    // MARK: - Properties
    
    private let configuration: FaceConfiguration
    private let detectionQueue = DispatchQueue(label: "com.nimbus.face.detector.queue", qos: .userInteractive)
    
    #if canImport(MLKitFaceDetection)
    private var mlKitDetector: FaceDetector?
    #endif
    
    private let visionSequenceHandler = VNSequenceRequestHandler()
    
    // MARK: - Initializer
    
    public init(configuration: FaceConfiguration = .default) {
        self.configuration = configuration
        setupDetector()
    }
    
    private func setupDetector() {
        #if canImport(MLKitFaceDetection)
        let options = FaceDetectorOptions()
        // FAST performance mode optimizes inference time (~10-15ms) for live camera streaming
        options.performanceMode = .fast
        options.landmarkMode = configuration.requireLandmarks ? .all : .none
        options.classificationMode = .all
        options.contourMode = .none
        options.minFaceSize = CGFloat(Float(max(0.18, configuration.minFaceSizeRatio)))
        options.isTrackingEnabled = true
        self.mlKitDetector = FaceDetector.faceDetector(options: options)
        print("[MLKitFaceDetector] 🚀 ML Kit FaceDetector initialized in FAST mode (minFaceSize: \(options.minFaceSize), landmarks: \(options.landmarkMode == .all ? "all" : "none"), classifications: all, tracking: true)")
        #endif
    }
    
    // MARK: - Public Detection Methods
    
    public func detectFaces(
        in sampleBuffer: CMSampleBuffer,
        orientation: CGImagePropertyOrientation,
        completion: @escaping (Result<[DetectedFace], FaceError>) -> Void
    ) {
        #if canImport(MLKitFaceDetection)
        if configuration.preferAppleVision {
            guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
                completion(.failure(.noFaceDetected))
                return
            }
            detectWithAppleVision(pixelBuffer: pixelBuffer, orientation: orientation, completion: completion)
        } else {
            detectWithMLKit(sampleBuffer: sampleBuffer, orientation: orientation, completion: completion)
        }
        #else
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            completion(.failure(.noFaceDetected))
            return
        }
        detectFaces(in: pixelBuffer, orientation: orientation, completion: completion)
        #endif
    }
    
    public func detectFaces(
        in pixelBuffer: CVPixelBuffer,
        orientation: CGImagePropertyOrientation,
        completion: @escaping (Result<[DetectedFace], FaceError>) -> Void
    ) {
        #if canImport(MLKitFaceDetection)
        if configuration.preferAppleVision {
            detectWithAppleVision(pixelBuffer: pixelBuffer, orientation: orientation, completion: completion)
        } else {
            // VisionImage(pixelBuffer:) is not available in ML Kit’s VisionImage API.
            // Create a UIImage from CVPixelBuffer and then use VisionImage(image:).
            guard let uiImage = MLKitFaceDetector.imageFromPixelBuffer(pixelBuffer) else {
                completion(.failure(.faceQualityFailed(reason: "Failed to convert pixel buffer to image.")))
                return
            }
            let image = VisionImage(image: uiImage)
            image.orientation = imageOrientation(from: orientation)
            detectWithMLKit(visionImage: image, pixelBuffer: pixelBuffer, completion: completion)
        }
        #else
        detectWithAppleVision(pixelBuffer: pixelBuffer, orientation: orientation, completion: completion)
        #endif
    }
    
    // MARK: - Google ML Kit Detection Implementation
    
    #if canImport(MLKitFaceDetection)
    private func detectWithMLKit(
        sampleBuffer: CMSampleBuffer,
        orientation: CGImagePropertyOrientation,
        completion: @escaping (Result<[DetectedFace], FaceError>) -> Void
    ) {
        guard let mlKitDetector = self.mlKitDetector else {
            print("[MLKitFaceDetector] ⚠️ ML Kit detector not initialized! Falling back to Apple Vision...")
            guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
                completion(.failure(.noFaceDetected))
                return
            }
            detectWithAppleVision(pixelBuffer: pixelBuffer, orientation: orientation, completion: completion)
            return
        }
        
        let visionImage = VisionImage(buffer: sampleBuffer)
        visionImage.orientation = imageOrientation(from: orientation)
        
        let width = CGFloat(CMSampleBufferGetImageBuffer(sampleBuffer).map { CVPixelBufferGetWidth($0) } ?? 640)
        let height = CGFloat(CMSampleBufferGetImageBuffer(sampleBuffer).map { CVPixelBufferGetHeight($0) } ?? 480)
        let frameSize = CGSize(width: width, height: height)
        let startTime = CFAbsoluteTimeGetCurrent()
        
        mlKitDetector.process(visionImage) { [weak self] faces, error in
            let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000
            
            if let error = error {
                print("[MLKitFaceDetector] ❌ ML Kit error (\(String(format: "%.1f", elapsedMs))ms): \(error.localizedDescription)")
                completion(.failure(.faceQualityFailed(reason: error.localizedDescription)))
                return
            }
            
            guard let faces = faces else {
                completion(.success([]))
                return
            }
            
            if faces.isEmpty {
                // If ML Kit found 0 faces, accurately report empty results.
                // Do NOT fall back to VNDetectFaceRectanglesRequest which produces false positives on objects.
                completion(.success([]))
                return
            } else {
                print("[MLKitFaceDetector] ⚡ ML Kit FAST detected \(faces.count) face(s) in \(String(format: "%.1f", elapsedMs))ms")
            }
            
            let detected = faces.compactMap { self?.mapMLKitFace($0, frameSize: frameSize) }
            completion(.success(detected))
        }
    }
    
    private func detectWithMLKit(
        visionImage: VisionImage,
        pixelBuffer: CVPixelBuffer,
        completion: @escaping (Result<[DetectedFace], FaceError>) -> Void
    ) {
        guard let mlKitDetector = self.mlKitDetector else {
            completion(.failure(.cameraSetupFailed("ML Kit Face Detector not initialized.")))
            return
        }
        
        let width = CGFloat(CVPixelBufferGetWidth(pixelBuffer))
        let height = CGFloat(CVPixelBufferGetHeight(pixelBuffer))
        let frameSize = CGSize(width: width, height: height)
        
        mlKitDetector.process(visionImage) { [weak self] faces, error in
            if let error = error {
                completion(.failure(.faceQualityFailed(reason: error.localizedDescription)))
                return
            }
            guard let faces = faces else {
                completion(.success([]))
                return
            }
            let detected = faces.compactMap { self?.mapMLKitFace($0, frameSize: frameSize) }
            completion(.success(detected))
        }
    }
    
    private func mapMLKitFace(_ face: Face, frameSize: CGSize) -> DetectedFace {
        let normBox = CGRect(
            x: max(0, face.frame.origin.x / frameSize.width),
            y: max(0, face.frame.origin.y / frameSize.height),
            width: min(1, face.frame.width / frameSize.width),
            height: min(1, face.frame.height / frameSize.height)
        )
        
        var landmarks: [FaceLandmarkType: CGPoint] = [:]
        
        if let leftEye = face.landmark(ofType: .leftEye)?.position {
            landmarks[.leftEye] = CGPoint(x: leftEye.x / frameSize.width, y: leftEye.y / frameSize.height)
        }
        if let rightEye = face.landmark(ofType: .rightEye)?.position {
            landmarks[.rightEye] = CGPoint(x: rightEye.x / frameSize.width, y: rightEye.y / frameSize.height)
        }
        if let nose = face.landmark(ofType: .noseBase)?.position {
            landmarks[.noseBase] = CGPoint(x: nose.x / frameSize.width, y: nose.y / frameSize.height)
        }
        if let mouthLeft = face.landmark(ofType: .mouthLeft)?.position {
            landmarks[.mouthLeft] = CGPoint(x: mouthLeft.x / frameSize.width, y: mouthLeft.y / frameSize.height)
        }
        if let mouthRight = face.landmark(ofType: .mouthRight)?.position {
            landmarks[.mouthRight] = CGPoint(x: mouthRight.x / frameSize.width, y: mouthRight.y / frameSize.height)
        }
        if let mouthBottom = face.landmark(ofType: .mouthBottom)?.position {
            landmarks[.mouthBottom] = CGPoint(x: mouthBottom.x / frameSize.width, y: mouthBottom.y / frameSize.height)
        }
        
        let trackingId = face.hasTrackingID ? face.trackingID : nil
        
        return DetectedFace(
            id: UUID(),
            trackingId: trackingId,
            normalizedBoundingBox: normBox,
            frameSize: frameSize,
            yawAngle: face.hasHeadEulerAngleY ? CGFloat(face.headEulerAngleY) : 0,
            pitchAngle: face.hasHeadEulerAngleX ? CGFloat(face.headEulerAngleX) : 0,
            rollAngle: face.hasHeadEulerAngleZ ? CGFloat(face.headEulerAngleZ) : 0,
            leftEyeOpenProbability: face.hasLeftEyeOpenProbability ? Float(face.leftEyeOpenProbability) : nil,
            rightEyeOpenProbability: face.hasRightEyeOpenProbability ? Float(face.rightEyeOpenProbability) : nil,
            smilingProbability: face.hasSmilingProbability ? Float(face.smilingProbability) : nil,
            landmarks: landmarks
        )
    }
    
    private func imageOrientation(from cgOrientation: CGImagePropertyOrientation) -> UIImage.Orientation {
        switch cgOrientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        }
    }
    #endif
    
    // MARK: - Native Apple Vision Detection (Robust Fallback)
    
    private func detectWithAppleVision(
        pixelBuffer: CVPixelBuffer,
        orientation: CGImagePropertyOrientation,
        completion: @escaping (Result<[DetectedFace], FaceError>) -> Void
    ) {
        let width = CGFloat(CVPixelBufferGetWidth(pixelBuffer))
        let height = CGFloat(CVPixelBufferGetHeight(pixelBuffer))
        let frameSize = CGSize(width: width, height: height)
        let startTime = CFAbsoluteTimeGetCurrent()
        
        if configuration.requireLandmarks {
            let request = VNDetectFaceLandmarksRequest { [weak self] request, error in
                let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000
                if let error = error {
                    print("[MLKitFaceDetector] ❌ Apple Vision landmarks error (\(String(format: "%.1f", elapsedMs))ms): \(error.localizedDescription)")
                    completion(.failure(.faceQualityFailed(reason: error.localizedDescription)))
                    return
                }
                guard let observations = request.results as? [VNFaceObservation] else {
                    completion(.success([]))
                    return
                }
                if !observations.isEmpty {
                    print("[MLKitFaceDetector] 👤 Apple Vision landmarks detected \(observations.count) face(s) in \(String(format: "%.1f", elapsedMs))ms")
                }
                let detected = observations.compactMap { self?.mapVisionObservation($0, frameSize: frameSize) }
                completion(.success(detected))
            }
            
            detectionQueue.async {
                do {
                    try self.visionSequenceHandler.perform([request], on: pixelBuffer, orientation: orientation)
                } catch {
                    print("[MLKitFaceDetector] ❌ Apple Vision landmarks sequence perform failed: \(error.localizedDescription)")
                    completion(.failure(.faceQualityFailed(reason: error.localizedDescription)))
                }
            }
        } else {
            // ULTRA-FAST: VNDetectFaceRectanglesRequest runs natively on Apple Neural Engine in ~2-4ms
            let request = VNDetectFaceRectanglesRequest { [weak self] request, error in
                let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000
                if let error = error {
                    print("[MLKitFaceDetector] ❌ Apple Vision rect error (\(String(format: "%.1f", elapsedMs))ms): \(error.localizedDescription)")
                    completion(.failure(.faceQualityFailed(reason: error.localizedDescription)))
                    return
                }
                guard let observations = request.results as? [VNFaceObservation] else {
                    completion(.success([]))
                    return
                }
                if !observations.isEmpty {
                    print("[MLKitFaceDetector] ⚡ Apple Vision FAST rect detected \(observations.count) face(s) in \(String(format: "%.1f", elapsedMs))ms")
                }
                let detected = observations.compactMap { self?.mapVisionObservation($0, frameSize: frameSize) }
                completion(.success(detected))
            }
            
            detectionQueue.async {
                do {
                    try self.visionSequenceHandler.perform([request], on: pixelBuffer, orientation: orientation)
                } catch {
                    print("[MLKitFaceDetector] ❌ Apple Vision rect sequence perform failed: \(error.localizedDescription)")
                    completion(.failure(.faceQualityFailed(reason: error.localizedDescription)))
                }
            }
        }
    }
    
    private func mapVisionObservation(_ obs: VNFaceObservation, frameSize: CGSize) -> DetectedFace {
        let box = obs.boundingBox
        let flippedBox = CGRect(
            x: box.origin.x,
            y: 1.0 - box.origin.y - box.height,
            width: box.width,
            height: box.height
        )
        
        var landmarks: [FaceLandmarkType: CGPoint] = [:]
        
        if let lm = obs.landmarks {
            if let leftEye = lm.leftEye?.normalizedPoints.first {
                landmarks[.leftEye] = CGPoint(
                    x: flippedBox.origin.x + leftEye.x * flippedBox.width,
                    y: flippedBox.origin.y + (1.0 - leftEye.y) * flippedBox.height
                )
            }
            if let rightEye = lm.rightEye?.normalizedPoints.first {
                landmarks[.rightEye] = CGPoint(
                    x: flippedBox.origin.x + rightEye.x * flippedBox.width,
                    y: flippedBox.origin.y + (1.0 - rightEye.y) * flippedBox.height
                )
            }
            if let nose = lm.nose?.normalizedPoints.first {
                landmarks[.noseBase] = CGPoint(
                    x: flippedBox.origin.x + nose.x * flippedBox.width,
                    y: flippedBox.origin.y + (1.0 - nose.y) * flippedBox.height
                )
            }
            if let outerLips = lm.outerLips?.normalizedPoints {
                if let left = outerLips.first {
                    landmarks[.mouthLeft] = CGPoint(
                        x: flippedBox.origin.x + left.x * flippedBox.width,
                        y: flippedBox.origin.y + (1.0 - left.y) * flippedBox.height
                    )
                }
                if outerLips.count > 1, let right = outerLips.last {
                    landmarks[.mouthRight] = CGPoint(
                        x: flippedBox.origin.x + right.x * flippedBox.width,
                        y: flippedBox.origin.y + (1.0 - right.y) * flippedBox.height
                    )
                }
            }
        }
        
        var yaw: CGFloat = 0
        var pitch: CGFloat = 0
        var roll: CGFloat = 0
        
        if let yawNum = obs.yaw?.doubleValue {
            yaw = CGFloat(yawNum * 180.0 / .pi)
        }
        if let pitchNum = obs.pitch?.doubleValue {
            pitch = CGFloat(pitchNum * 180.0 / .pi)
        }
        if let rollNum = obs.roll?.doubleValue {
            roll = CGFloat(rollNum * 180.0 / .pi)
        }
        
        return DetectedFace(
            id: UUID(),
            trackingId: nil,
            normalizedBoundingBox: flippedBox,
            frameSize: frameSize,
            yawAngle: yaw,
            pitchAngle: pitch,
            rollAngle: roll,
            leftEyeOpenProbability: nil,
            rightEyeOpenProbability: nil,
            smilingProbability: nil,
            landmarks: landmarks
        )
    }
}

// MARK: - Helpers

extension MLKitFaceDetector {
    /// Converts a CVPixelBuffer to UIImage in .bgra or compatible formats.
    static func imageFromPixelBuffer(_ pixelBuffer: CVPixelBuffer) -> UIImage? {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext(options: nil)
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
