//
//  FaceVerifier.swift
//  Nimbus
//
//  Production-ready biometric matching engine.
//  Implements vDSP-accelerated cosine similarity calculation,
//  duplicate registration detection across stored biometric vectors,
//  and identity verification with configurable confidence thresholds.
//

import Foundation
import Accelerate

public protocol FaceVerifierProtocol {
    /// Computes cosine similarity between two normalized feature vectors.
    func computeSimilarity(_ vectorA: [Float], _ vectorB: [Float]) -> Float
    
    /// Checks if a candidate embedding is a duplicate of any existing registered user.
    func checkForDuplicate(
        candidate: [Float],
        registeredFaces: [RegisteredFace],
        threshold: Float
    ) -> (isDuplicate: Bool, matchedFace: RegisteredFace?, similarity: Float)
    
    /// Verifies candidate embedding against target user's registered face embedding.
    func verify(
        candidate: [Float],
        targetUserFace: RegisteredFace,
        threshold: Float
    ) -> FaceVerificationResult
}

public final class FaceVerifier: FaceVerifierProtocol {
    
    // MARK: - Properties
    
    private let configuration: FaceConfiguration
    
    // MARK: - Initializer
    
    public init(configuration: FaceConfiguration = .default) {
        self.configuration = configuration
    }
    
    // MARK: - Cosine Similarity Calculation
    
    /// Computes cosine similarity between two high-dimensional vectors using Apple's Accelerate framework.
    /// Since vectors are pre-normalized to unit length (L2 norm = 1.0), cosine similarity is the dot product.
    public func computeSimilarity(_ vectorA: [Float], _ vectorB: [Float]) -> Float {
        guard !vectorA.isEmpty, vectorA.count == vectorB.count else { return 0.0 }
        
        let count = vDSP_Length(vectorA.count)
        var dotProduct: Float = 0.0
        
        vDSP_dotpr(vectorA, 1, vectorB, 1, &dotProduct, count)
        
        return max(-1.0, min(1.0, dotProduct))
    }
    
    // MARK: - Duplicate Detection (Registration)
    
    /// Scans the candidate face embedding against all existing registered users.
    /// If any user produces a similarity score >= threshold, duplicate registration is rejected.
    public func checkForDuplicate(
        candidate: [Float],
        registeredFaces: [RegisteredFace],
        threshold: Float
    ) -> (isDuplicate: Bool, matchedFace: RegisteredFace?, similarity: Float) {
        var bestMatch: RegisteredFace?
        var highestSimilarity: Float = -1.0
        
        for face in registeredFaces {
            let sim = computeSimilarity(candidate, face.embedding)
            if sim > highestSimilarity {
                highestSimilarity = sim
                bestMatch = face
            }
        }
        
        let isDuplicate = highestSimilarity >= threshold
        if isDuplicate, let match = bestMatch {
            print("[FaceVerifier] ⚠️ Duplicate detected: Matched with '\(match.userId)' (\(match.userName)) similarity=\(highestSimilarity), threshold=\(threshold)")
        } else {
            print("[FaceVerifier] ✅ Duplicate check PASSED: Highest similarity is \(highestSimilarity) (threshold: \(threshold))")
        }
        return (isDuplicate, isDuplicate ? bestMatch : nil, highestSimilarity)
    }
    
    // MARK: - Identity Verification (Punch In / Out)
    
    /// Compares the candidate live face embedding against the registered face for the user.
    public func verify(
        candidate: [Float],
        targetUserFace: RegisteredFace,
        threshold: Float
    ) -> FaceVerificationResult {
        let similarity = computeSimilarity(candidate, targetUserFace.embedding)
        let isMatch = similarity >= threshold
        
        return FaceVerificationResult(
            isMatch: isMatch,
            similarity: similarity,
            threshold: threshold,
            targetUserId: targetUserFace.userId,
            matchedFace: isMatch ? targetUserFace : nil
        )
    }
}
