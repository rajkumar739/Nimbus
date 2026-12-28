//
//  FaceEmbeddingManager.swift
//  Nimbus
//
//  Core ML Face Embedding extractor and multi-frame vector aggregator.
//  Extracts normalized high-dimensional biometric vectors from live camera frames,
//  supports custom Core ML models (MobileFaceNet/FaceNet), and aggregates multiple
//  consecutive frames for noise reduction and maximum verification accuracy.
//

import UIKit
import CoreML
import Vision
import Accelerate

public protocol FaceEmbeddingManagerProtocol {
    /// Extracts a normalized embedding vector for a single face crop.
    func extractEmbedding(
        from pixelBuffer: CVPixelBuffer,
        faceBoundingBox: CGRect,
        completion: @escaping (Result<[Float], FaceError>) -> Void
    )
    
    /// Extracts a normalized embedding vector from a cropped face `UIImage`.
    func extractEmbedding(
        from image: UIImage,
        completion: @escaping (Result<[Float], FaceError>) -> Void
    )

    /// Computes the averaged and L2-normalized embedding from multiple candidate frame embeddings.
    func aggregateEmbeddings(_ embeddings: [[Float]]) -> [Float]
    
    /// Creates a cropped thumbnail image of the face for storage and UI preview.
    func createThumbnail(
        from pixelBuffer: CVPixelBuffer,
        faceBoundingBox: CGRect
    ) -> UIImage?
}

public final class FaceEmbeddingManager: FaceEmbeddingManagerProtocol {
    
    // MARK: - Properties
    
    private let configuration: FaceConfiguration
    private var customCoreMLModel: MLModel?
    private let processingQueue = DispatchQueue(label: "com.nimbus.face.embedding.queue", qos: .userInitiated)
    
    // MARK: - Initializer
    
    public init(configuration: FaceConfiguration = .default, customModelName: String? = nil) {
        self.configuration = configuration
        loadCustomCoreMLModel(named: customModelName)
    }
    
    // MARK: - Model Loading
    
    /// Attempts to load a bundled compiled Core ML model (e.g. MobileFaceNet).
    private func loadCustomCoreMLModel(named modelName: String?) {
        guard let name = modelName else { return }
        if let modelURL = Bundle.main.url(forResource: name, withExtension: "mlmodelc") ??
                          Bundle.main.url(forResource: name, withExtension: "mlmodel") {
            do {
                self.customCoreMLModel = try MLModel(contentsOf: modelURL)
            } catch {
                print("[FaceEmbeddingManager] Warning: Could not load CoreML model \(name): \(error.localizedDescription)")
            }
        }
    }
    
    /// Allows setting a custom compiled MLModel at runtime.
    public func setCoreMLModel(_ model: MLModel) {
        self.customCoreMLModel = model
    }
    
    // MARK: - Public Extraction
    
    public func extractEmbedding(
        from pixelBuffer: CVPixelBuffer,
        faceBoundingBox: CGRect,
        completion: @escaping (Result<[Float], FaceError>) -> Void
    ) {
        processingQueue.async { [weak self] in
            guard let self = self else { return }
            
            // 1. Crop face from pixel buffer with margin
            guard let croppedBuffer = self.cropFacePixelBuffer(from: pixelBuffer, boundingBox: faceBoundingBox) else {
                completion(.failure(.embeddingGenerationFailed("Could not crop face region from pixel buffer.")))
                return
            }
            
            // 2. Use Custom Core ML Model if configured
            if let customModel = self.customCoreMLModel {
                self.runCustomCoreMLInference(model: customModel, pixelBuffer: croppedBuffer, completion: completion)
                return
            }
            
            // 3. Fallback to native high-accuracy Feature Print extractor
            self.runVisionFeaturePrint(pixelBuffer: croppedBuffer, completion: completion)
        }
    }

    public func extractEmbedding(
        from image: UIImage,
        completion: @escaping (Result<[Float], FaceError>) -> Void
    ) {
        processingQueue.async { [weak self] in
            guard let self = self else { return }

            guard let pixelBuffer = self.resizedPixelBuffer(from: image) else {
                completion(.failure(.embeddingGenerationFailed("Could not prepare face image for biometric comparison.")))
                return
            }

            if let customModel = self.customCoreMLModel {
                self.runCustomCoreMLInference(model: customModel, pixelBuffer: pixelBuffer, completion: completion)
                return
            }

            self.runVisionFeaturePrint(pixelBuffer: pixelBuffer, completion: completion)
        }
    }
    
    // MARK: - Core ML Inference
    
    private func runCustomCoreMLInference(
        model: MLModel,
        pixelBuffer: CVPixelBuffer,
        completion: @escaping (Result<[Float], FaceError>) -> Void
    ) {
        do {
            let inputDescriptions = model.modelDescription.inputDescriptionsByName
            guard let inputName = inputDescriptions.first(where: { $0.value.type == .image })?.key
                    ?? inputDescriptions.keys.first else {
                completion(.failure(.embeddingGenerationFailed("Model inputs do not match expected image feature.")))
                return
            }
            
            let featureValue = MLFeatureValue(pixelBuffer: pixelBuffer)
            let provider = try MLDictionaryFeatureProvider(dictionary: [inputName: featureValue])
            let prediction = try model.prediction(from: provider)
            
            guard let outputName = model.modelDescription.outputDescriptionsByName.keys.first,
                  let outputValue = prediction.featureValue(for: outputName),
                  let multiArray = outputValue.multiArrayValue else {
                completion(.failure(.embeddingGenerationFailed("Failed to read output vector from CoreML prediction.")))
                return
            }
            
            let count = multiArray.count
            var rawVector = [Float](repeating: 0, count: count)
            for i in 0..<count {
                rawVector[i] = multiArray[i].floatValue
            }
            
            let normalized = self.l2Normalize(rawVector)
            completion(.success(normalized))
        } catch {
            completion(.failure(.embeddingGenerationFailed(error.localizedDescription)))
        }
    }
    
    // MARK: - Native Vision Feature Print Extraction
    
    private func runVisionFeaturePrint(
        pixelBuffer: CVPixelBuffer,
        completion: @escaping (Result<[Float], FaceError>) -> Void
    ) {
        let request = VNGenerateImageFeaturePrintRequest()
        request.imageCropAndScaleOption = .scaleFill
        
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
        do {
            try handler.perform([request])
            guard let result = request.results?.first as? VNFeaturePrintObservation else {
                print("[FaceEmbeddingManager] ❌ Feature print observation was empty")
                completion(.failure(.embeddingGenerationFailed("Feature print observation was empty.")))
                return
            }
            
            let data = result.data
            let floatCount = result.elementCount
            var floats = [Float](repeating: 0, count: floatCount)
            _ = data.withUnsafeBytes { buffer in
                memcpy(&floats, buffer.baseAddress!, floatCount * MemoryLayout<Float>.size)
            }
            
            let normalized = self.l2Normalize(floats)
            print("[FaceEmbeddingManager] 🧬 Vision feature print generated successfully (\(normalized.count) dimensions)")
            completion(.success(normalized))
        } catch {
            print("[FaceEmbeddingManager] ❌ Vision feature print extraction error: \(error.localizedDescription)")
            completion(.failure(.embeddingGenerationFailed(error.localizedDescription)))
        }
    }
    
    // MARK: - Multi-Frame Aggregation
    
    /// Computes the average vector across multiple valid frames and L2-normalizes the result.
    public func aggregateEmbeddings(_ embeddings: [[Float]]) -> [Float] {
        guard !embeddings.isEmpty else { return [] }
        guard embeddings.count > 1 else { return embeddings[0] }
        
        let dimension = embeddings[0].count
        var centroid = [Float](repeating: 0, count: dimension)
        
        for vector in embeddings {
            guard vector.count == dimension else { continue }
            vDSP_vadd(centroid, 1, vector, 1, &centroid, 1, vDSP_Length(dimension))
        }
        
        var divisor = Float(embeddings.count)
        vDSP_vsdiv(centroid, 1, &divisor, &centroid, 1, vDSP_Length(dimension))
        
        return l2Normalize(centroid)
    }
    
    // MARK: - L2 Normalization (vDSP accelerated)
    
    public func l2Normalize(_ vector: [Float]) -> [Float] {
        guard !vector.isEmpty else { return [] }
        
        var sumSquares: Float = 0
        vDSP_svesq(vector, 1, &sumSquares, vDSP_Length(vector.count))
        let norm = sqrt(sumSquares)
        
        guard norm > 0.000001 else { return vector }
        
        var normalized = [Float](repeating: 0, count: vector.count)
        var divisor = norm
        vDSP_vsdiv(vector, 1, &divisor, &normalized, 1, vDSP_Length(vector.count))
        
        return normalized
    }
    
    // MARK: - Image & Pixel Buffer Utilities
    
    private func cropFacePixelBuffer(from source: CVPixelBuffer, boundingBox: CGRect) -> CVPixelBuffer? {
        CVPixelBufferLockBaseAddress(source, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(source, .readOnly) }
        
        let width = CGFloat(CVPixelBufferGetWidth(source))
        let height = CGFloat(CVPixelBufferGetHeight(source))
        
        let marginX = boundingBox.width * 0.15
        let marginY = boundingBox.height * 0.15
        
        let expandedBox = CGRect(
            x: max(0, boundingBox.origin.x - marginX),
            y: max(0, boundingBox.origin.y - marginY),
            width: min(1.0 - boundingBox.origin.x, boundingBox.width + (marginX * 2)),
            height: min(1.0 - boundingBox.origin.y, boundingBox.height + (marginY * 2))
        )
        
        // In CIImage coordinate system, (0,0) is at bottom-left, whereas normalized boundingBox is top-left.
        let ciCropY = max(0, (1.0 - expandedBox.origin.y - expandedBox.height) * height)
        let cropRect = CGRect(
            x: max(0, expandedBox.origin.x * width),
            y: ciCropY,
            width: min(width, expandedBox.width * width),
            height: min(height, expandedBox.height * height)
        ).integral
        
        let ciImage = CIImage(cvPixelBuffer: source).cropped(to: cropRect)
        return renderResizedPixelBuffer(from: ciImage, sourceRect: cropRect)
    }

    private func resizedPixelBuffer(from image: UIImage) -> CVPixelBuffer? {
        guard let ciImage = CIImage(image: image) ?? image.cgImage.map({ CIImage(cgImage: $0) }) else {
            return nil
        }

        let extent = ciImage.extent
        guard extent.width > 0, extent.height > 0 else { return nil }
        return renderResizedPixelBuffer(from: ciImage, sourceRect: extent)
    }

    private func renderResizedPixelBuffer(from ciImage: CIImage, sourceRect: CGRect) -> CVPixelBuffer? {
        guard sourceRect.width > 0, sourceRect.height > 0 else { return nil }

        let targetSize = CGSize(width: 112, height: 112)
        var newBuffer: CVPixelBuffer?
        let attrs = [
            kCVPixelBufferCGImageCompatibilityKey: kCFBooleanTrue,
            kCVPixelBufferCGBitmapContextCompatibilityKey: kCFBooleanTrue
        ] as CFDictionary

        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(targetSize.width),
            Int(targetSize.height),
            kCVPixelFormatType_32BGRA,
            attrs,
            &newBuffer
        )

        guard status == kCVReturnSuccess, let buffer = newBuffer else { return nil }

        let scaleX = targetSize.width / sourceRect.width
        let scaleY = targetSize.height / sourceRect.height
        let transformed = ciImage
            .transformed(by: CGAffineTransform(translationX: -sourceRect.origin.x, y: -sourceRect.origin.y))
            .transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

        CIContext(options: nil).render(transformed, to: buffer)
        return buffer
    }
    
    public func createThumbnail(from pixelBuffer: CVPixelBuffer, faceBoundingBox: CGRect) -> UIImage? {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        
        let width = CGFloat(CVPixelBufferGetWidth(pixelBuffer))
        let height = CGFloat(CVPixelBufferGetHeight(pixelBuffer))
        
        let marginX = faceBoundingBox.width * 0.20
        let marginY = faceBoundingBox.height * 0.20
        let expandedBox = CGRect(
            x: max(0, faceBoundingBox.origin.x - marginX),
            y: max(0, faceBoundingBox.origin.y - marginY),
            width: min(1.0 - faceBoundingBox.origin.x, faceBoundingBox.width + (marginX * 2)),
            height: min(1.0 - faceBoundingBox.origin.y, faceBoundingBox.height + (marginY * 2))
        )
        
        // In CIImage coordinate system, (0,0) is at bottom-left, whereas normalized boundingBox is top-left.
        let ciCropY = max(0, (1.0 - expandedBox.origin.y - expandedBox.height) * height)
        let cropRect = CGRect(
            x: max(0, expandedBox.origin.x * width),
            y: ciCropY,
            width: min(width, expandedBox.width * width),
            height: min(height, expandedBox.height * height)
        ).integral
        
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer).cropped(to: cropRect)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return nil }
        
        return UIImage(cgImage: cgImage)
    }
}

// MARK: - Embedding Vector Base64 Serialization (Android Compatible)

extension Array where Element == Float {
    /// Encodes a [Float] face embedding vector into a big-endian Base64 string matching Android's ByteBuffer format.
    public func toBase64Embedding() -> String {
        var data = Data(capacity: self.count * 4)
        for value in self {
            var bigEndian = value.bitPattern.bigEndian
            data.append(Data(bytes: &bigEndian, count: MemoryLayout<UInt32>.size))
        }
        return data.base64EncodedString()
    }
    
    /// Decodes a Base64 string back into a [Float] face embedding vector.
    public static func fromBase64Embedding(_ base64String: String) -> [Float]? {
        guard let data = Data(base64Encoded: base64String), data.count >= 4, data.count % 4 == 0 else {
            return nil
        }
        let count = data.count / 4
        var result = [Float](repeating: 0, count: count)
        for i in 0..<count {
            var bigEndianValue: UInt32 = 0
            _ = Swift.withUnsafeMutableBytes(of: &bigEndianValue) { dest in
                data.copyBytes(to: dest, from: (i * 4)..<((i + 1) * 4))
            }
            let hostValue = UInt32(bigEndian: bigEndianValue)
            result[i] = Float(bitPattern: hostValue)
        }
        return result
    }
}

