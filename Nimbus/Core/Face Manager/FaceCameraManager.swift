//
//  FaceCameraManager.swift
//  Nimbus
//
//  AVFoundation-based live camera manager for real-time video capture,
//  front/back camera routing, orientation mapping, and frame dispatching.
//

import UIKit
import AVFoundation

public protocol FaceCameraManagerDelegate: AnyObject {
    /// Dispatched for every video frame received from the camera hardware.
    func cameraManager(
        _ manager: FaceCameraManager,
        didOutput sampleBuffer: CMSampleBuffer,
        pixelBuffer: CVPixelBuffer,
        orientation: CGImagePropertyOrientation
    )
    
    /// Dispatched when a camera error or permission failure occurs.
    func cameraManager(_ manager: FaceCameraManager, didFailWithError error: FaceError)
}

public final class FaceCameraManager: NSObject {
    
    // MARK: - Properties
    
    public weak var delegate: FaceCameraManagerDelegate?
    
    private let captureSession = AVCaptureSession()
    private let videoDataOutput = AVCaptureVideoDataOutput()
    private let cameraQueue = DispatchQueue(label: "com.nimbus.camera.videoQueue", qos: .userInteractive)
    
    private var videoDeviceInput: AVCaptureDeviceInput?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    private var isSessionRunning = false
    private var isProcessingPaused = false
    
    private let configuration: FaceConfiguration
    
    // MARK: - Initializer
    
    public init(configuration: FaceConfiguration = .default) {
        self.configuration = configuration
        super.init()
    }
    
    deinit {
        stopCapture()
    }
    
    // MARK: - Permission Checking
    
    public static func checkCameraPermission(completion: @escaping (Bool) -> Void) {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        print("[FaceCameraManager] 📷 Checking camera permission: status = \(status.rawValue)")
        switch status {
        case .authorized:
            print("[FaceCameraManager] ✅ Camera permission is AUTHORIZED")
            completion(true)
        case .notDetermined:
            print("[FaceCameraManager] ❓ Camera permission is NOT DETERMINED - requesting access...")
            AVCaptureDevice.requestAccess(for: .video) { granted in
                print("[FaceCameraManager] 📷 Camera permission request completed. Granted: \(granted)")
                DispatchQueue.main.async { completion(granted) }
            }
        case .denied, .restricted:
            print("[FaceCameraManager] ❌ Camera permission is DENIED or RESTRICTED")
            completion(false)
        @unknown default:
            print("[FaceCameraManager] ❌ Camera permission unknown status")
            completion(false)
        }
    }
    
    // MARK: - Setup Preview Layer
    
    /// Binds the live camera preview to a specified host view.
    public func attachPreview(to containerView: UIView) {
        print("[FaceCameraManager] 🖼️ Attaching camera preview to view (bounds: \(containerView.bounds))")
        if previewLayer == nil {
            let layer = AVCaptureVideoPreviewLayer(session: captureSession)
            layer.videoGravity = .resizeAspectFill
            self.previewLayer = layer
        }
        
        guard let layer = previewLayer else { return }
        layer.frame = containerView.bounds
        
        // Ensure connection orientation matches current device orientation
        if let connection = layer.connection, connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
            if configuration.cameraPosition == .front && connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
        }
        
        if layer.superlayer != containerView.layer {
            layer.removeFromSuperlayer()
            containerView.layer.insertSublayer(layer, at: 0)
            print("[FaceCameraManager] ✅ Preview layer inserted into container view")
        }
    }
    
    /// Updates preview layer frame when parent layout changes.
    public func updatePreviewBounds(to rect: CGRect) {
        previewLayer?.frame = rect
    }
    
    // MARK: - Capture Lifecycle
    
    /// Configures hardware device and starts live frame capture.
    public func startCapture() {
        print("[FaceCameraManager] 🎬 startCapture() called")
        self.isProcessingPaused = false
        FaceCameraManager.checkCameraPermission { [weak self] granted in
            guard let self = self else { return }
            guard granted else {
                print("[FaceCameraManager] ❌ startCapture aborted: Camera permission not granted")
                self.delegate?.cameraManager(self, didFailWithError: .cameraPermissionDenied)
                return
            }
            
            self.cameraQueue.async {
                self.setupCaptureSessionIfNeeded()
                if !self.captureSession.isRunning {
                    print("[FaceCameraManager] 🟢 Starting AVCaptureSession...")
                    self.captureSession.startRunning()
                    self.isSessionRunning = true
                    print("[FaceCameraManager] ✅ AVCaptureSession is now RUNNING")
                } else {
                    print("[FaceCameraManager] ℹ️ AVCaptureSession is already running")
                }
            }
        }
    }
    
    /// Stops the live camera session.
    public func stopCapture() {
        print("[FaceCameraManager] ⏹️ stopCapture() called")
        cameraQueue.async { [weak self] in
            guard let self = self else { return }
            if self.captureSession.isRunning {
                self.captureSession.stopRunning()
                self.isSessionRunning = false
                print("[FaceCameraManager] 🛑 AVCaptureSession stopped")
            }
        }
    }
    
    /// Temporarily suspends frame delivery to delegates without killing the hardware stream.
    public func pauseProcessing() {
        print("[FaceCameraManager] ⏸️ pauseProcessing() called")
        isProcessingPaused = true
    }
    
    /// Resumes frame delivery to delegates.
    public func resumeProcessing() {
        print("[FaceCameraManager] ▶️ resumeProcessing() called")
        isProcessingPaused = false
    }
    
    // MARK: - Session Configuration
    
    private func setupCaptureSessionIfNeeded() {
        guard captureSession.inputs.isEmpty else {
            print("[FaceCameraManager] ℹ️ Capture session already has inputs configured")
            return
        }
        
        print("[FaceCameraManager] ⚙️ Configuring AVCaptureSession...")
        captureSession.beginConfiguration()
        
        if captureSession.canSetSessionPreset(configuration.sessionPreset) {
            captureSession.sessionPreset = configuration.sessionPreset
        } else {
            captureSession.sessionPreset = .high
        }
        
        // Select Camera Device
        let preferredPosition = configuration.cameraPosition
        let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: preferredPosition)
            ?? AVCaptureDevice.default(for: .video)
        
        guard let camera = device else {
            captureSession.commitConfiguration()
            let errMsg = "No video camera available on this device."
            print("[FaceCameraManager] ❌ Hardware Error: \(errMsg)")
            delegate?.cameraManager(self, didFailWithError: .cameraSetupFailed(errMsg))
            return
        }
        
        print("[FaceCameraManager] 📷 Using Camera Device: \(camera.localizedName) (position: \(preferredPosition == .front ? "front" : "back"))")
        
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if captureSession.canAddInput(input) {
                captureSession.addInput(input)
                self.videoDeviceInput = input
                print("[FaceCameraManager] ✅ Camera input added to session")
            } else {
                captureSession.commitConfiguration()
                let errMsg = "Could not add video input to session."
                print("[FaceCameraManager] ❌ \(errMsg)")
                delegate?.cameraManager(self, didFailWithError: .cameraSetupFailed(errMsg))
                return
            }
        } catch {
            captureSession.commitConfiguration()
            print("[FaceCameraManager] ❌ Failed to create AVCaptureDeviceInput: \(error.localizedDescription)")
            delegate?.cameraManager(self, didFailWithError: .cameraSetupFailed(error.localizedDescription))
            return
        }
        
        // Configure Video Output
        videoDataOutput.alwaysDiscardsLateVideoFrames = true
        videoDataOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)
        ]
        videoDataOutput.setSampleBufferDelegate(self, queue: cameraQueue)
        
        if captureSession.canAddOutput(videoDataOutput) {
            captureSession.addOutput(videoDataOutput)
            print("[FaceCameraManager] ✅ Video data output added to session")
        } else {
            captureSession.commitConfiguration()
            let errMsg = "Could not add video data output to session."
            print("[FaceCameraManager] ❌ \(errMsg)")
            delegate?.cameraManager(self, didFailWithError: .cameraSetupFailed(errMsg))
            return
        }
        
        // Configure Connection
        if let connection = videoDataOutput.connection(with: .video) {
            if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
            if preferredPosition == .front && connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
        }
        
        captureSession.commitConfiguration()
        print("[FaceCameraManager] ✅ AVCaptureSession successfully configured")
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension FaceCameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    
    private static var totalFramesDelivered: Int = 0
    private static var lastLogTimestamp: TimeInterval = 0
    private static var droppedCount: Int = 0
    
    public func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        FaceCameraManager.totalFramesDelivered += 1
        let currentCount = FaceCameraManager.totalFramesDelivered
        let now = Date().timeIntervalSince1970
        
        if currentCount == 1 {
            print("[FaceCameraManager] 🟢 First camera frame delivered! Delegate: \(delegate != nil ? "CONNECTED (\(type(of: delegate!)))" : "NIL ⚠️")")
        } else if now - FaceCameraManager.lastLogTimestamp >= 2.0 {
            FaceCameraManager.lastLogTimestamp = now
            print("[FaceCameraManager] 🎥 Camera output active: \(currentCount) frames delivered (Delegate: \(delegate != nil ? "CONNECTED" : "NIL ⚠️"))")
        }
        
        guard !isProcessingPaused else { return }
        
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            print("[FaceCameraManager] ⚠️ Failed to get pixel buffer from sample buffer")
            return
        }
        
        let orientation: CGImagePropertyOrientation = .up
        
        if delegate == nil && currentCount % 30 == 0 {
            print("[FaceCameraManager] ⚠️ Warning: Frame dropped because FaceCameraManager.delegate is NIL!")
        }
        
        delegate?.cameraManager(
            self,
            didOutput: sampleBuffer,
            pixelBuffer: pixelBuffer,
            orientation: orientation
        )
    }
    
    public func captureOutput(
        _ output: AVCaptureOutput,
        didDrop sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        FaceCameraManager.droppedCount += 1
        if FaceCameraManager.droppedCount % 30 == 1 {
            print("[FaceCameraManager] ⚠️ Camera pipeline dropped late frame (Total dropped: \(FaceCameraManager.droppedCount))")
        }
    }
}
