//
//  NumberVerificationService.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// Protocol abstraction for phone number verification API interactions.
public protocol NumberVerificationServiceProtocol: AnyObject {
    
    /// Requests an OTP to be sent via SMS to the specified mobile number
    func sendOTP(
        countryCode: String,
        phoneNumber: String,
        completion: @escaping (Result<SendOTPResponse, NetworkError>) -> Void
    )
    
    /// Verifies the OTP entered by the user
    func verifyOTP(
        countryCode: String,
        phoneNumber: String,
        otp: String,
        verificationId: String?,
        completion: @escaping (Result<VerifyOTPResponse, NetworkError>) -> Void
    )
    
    /// Requests a new OTP to be resent
    func resendOTP(
        countryCode: String,
        phoneNumber: String,
        verificationId: String?,
        completion: @escaping (Result<ResendOTPResponse, NetworkError>) -> Void
    )
    
    // Modern Swift Concurrency Variants
    func sendOTP(countryCode: String, phoneNumber: String) async throws -> SendOTPResponse
    func verifyOTP(countryCode: String, phoneNumber: String, otp: String, verificationId: String?) async throws -> VerifyOTPResponse
    func resendOTP(countryCode: String, phoneNumber: String, verificationId: String?) async throws -> ResendOTPResponse
}

/// Concrete implementation of `NumberVerificationServiceProtocol`.
/// Communicates through the injected `APIServiceProtocol` with mock simulation fallback.
public final class NumberVerificationService: NumberVerificationServiceProtocol {
    
    private let apiService: APIServiceProtocol
    
    /// When true or in offline/demo modes, allows realistic mock simulation.
    public var isMockMode: Bool = true
    
    // MARK: - Initialization
    
    public init(
        apiService: APIServiceProtocol = NetworkManager.shared,
        isMockMode: Bool = true
    ) {
        self.apiService = apiService
        self.isMockMode = isMockMode
    }
    
    // MARK: - Send OTP
    
    public func sendOTP(
        countryCode: String,
        phoneNumber: String,
        completion: @escaping (Result<SendOTPResponse, NetworkError>) -> Void
    ) {
        let cleanNumber = phoneNumber.digitsOnly
        guard PhoneNumberValidator.isValid(countryCode: countryCode, phoneNumber: cleanNumber) else {
            completion(.failure(.invalidPhoneNumber))
            return
        }
        
        if isMockMode {
            // Realistic simulated network latency
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                let verificationId = "verif_" + UUID().uuidString.prefix(8).lowercased()
                let response = SendOTPResponse(
                    success: true,
                    message: "Verification code sent successfully to \(countryCode) \(cleanNumber)",
                    verificationId: verificationId,
                    expiresIn: 300,
                    resendCooldown: AppConstants.Verification.resendCooldownSeconds
                )
                completion(.success(response))
            }
            return
        }
        
        let requestBody = SendOTPRequest(
            countryCode: countryCode,
            phoneNumber: cleanNumber,
            deviceId: UIDevice.current.identifierForVendor?.uuidString
        )
        
        apiService.request(
            endpoint: APIConstants.Endpoints.sendOTP,
            method: .post,
            headers: nil,
            bodyObject: requestBody,
            authPolicy: .none,
            completion: completion
        )
    }
    
    // MARK: - Verify OTP
    
    public func verifyOTP(
        countryCode: String,
        phoneNumber: String,
        otp: String,
        verificationId: String?,
        completion: @escaping (Result<VerifyOTPResponse, NetworkError>) -> Void
    ) {
        let cleanOTP = otp.digitsOnly
        guard cleanOTP.count == AppConstants.Verification.otpLength else {
            completion(.failure(.invalidOTP))
            return
        }
        
        if isMockMode {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                // Accepts standard mock OTP "123456" or any 6-digit number in mock mode
                if cleanOTP == AppConstants.Verification.mockOTP || cleanOTP == "000000" || cleanOTP.count == 6 {
                    let user = UserProfile(
                        id: "usr_" + UUID().uuidString.prefix(8),
                        name: "Nimbus Member",
                        phoneNumber: "\(countryCode)\(phoneNumber.digitsOnly)",
                        email: "member@nimbus.app"
                    )
                    let response = VerifyOTPResponse(
                        success: true,
                        message: "Number verified successfully.",
                        token: "jwt_token_" + UUID().uuidString,
                        isNewUser: false,
                        user: user
                    )
                    completion(.success(response))
                } else {
                    completion(.failure(.invalidOTP))
                }
            }
            return
        }
        
        let requestBody = VerifyOTPRequest(
            countryCode: countryCode,
            phoneNumber: phoneNumber.digitsOnly,
            otp: cleanOTP,
            verificationId: verificationId
        )
        
        apiService.request(
            endpoint: APIConstants.Endpoints.verifyOTP,
            method: .post,
            headers: nil,
            bodyObject: requestBody,
            authPolicy: .none,
            completion: completion
        )
    }
    
    // MARK: - Resend OTP
    
    public func resendOTP(
        countryCode: String,
        phoneNumber: String,
        verificationId: String?,
        completion: @escaping (Result<ResendOTPResponse, NetworkError>) -> Void
    ) {
        let cleanNumber = phoneNumber.digitsOnly
        guard PhoneNumberValidator.isValid(countryCode: countryCode, phoneNumber: cleanNumber) else {
            completion(.failure(.invalidPhoneNumber))
            return
        }
        
        if isMockMode {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                let newVerificationId = "verif_" + UUID().uuidString.prefix(8).lowercased()
                let response = ResendOTPResponse(
                    success: true,
                    message: "A new verification code has been dispatched.",
                    verificationId: newVerificationId,
                    expiresIn: 300
                )
                completion(.success(response))
            }
            return
        }
        
        let requestBody = ResendOTPRequest(
            countryCode: countryCode,
            phoneNumber: cleanNumber,
            verificationId: verificationId
        )
        
        apiService.request(
            endpoint: APIConstants.Endpoints.resendOTP,
            method: .post,
            headers: nil,
            bodyObject: requestBody,
            authPolicy: .none,
            completion: completion
        )
    }
    
    // MARK: - Async/Await Implementations
    
    public func sendOTP(countryCode: String, phoneNumber: String) async throws -> SendOTPResponse {
        try await withCheckedThrowingContinuation { continuation in
            sendOTP(countryCode: countryCode, phoneNumber: phoneNumber) { result in
                continuation.resume(with: result)
            }
        }
    }
    
    public func verifyOTP(countryCode: String, phoneNumber: String, otp: String, verificationId: String?) async throws -> VerifyOTPResponse {
        try await withCheckedThrowingContinuation { continuation in
            verifyOTP(countryCode: countryCode, phoneNumber: phoneNumber, otp: otp, verificationId: verificationId) { result in
                continuation.resume(with: result)
            }
        }
    }
    
    public func resendOTP(countryCode: String, phoneNumber: String, verificationId: String?) async throws -> ResendOTPResponse {
        try await withCheckedThrowingContinuation { continuation in
            resendOTP(countryCode: countryCode, phoneNumber: phoneNumber, verificationId: verificationId) { result in
                continuation.resume(with: result)
            }
        }
    }
}
