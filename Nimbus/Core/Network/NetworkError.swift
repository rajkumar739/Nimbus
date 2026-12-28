//
//  NetworkError.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

/// Comprehensive networking errors for standard and verification-specific API operations.
public enum NetworkError: LocalizedError, Equatable {
    case invalidURL
    case invalidRequest
    case noInternetConnection
    case timeout
    case serverError(statusCode: Int, message: String?)
    case decodingError(description: String)
    case unauthorized
    case tokenExpired
    case rateLimitExceeded(retryAfter: Int?)
    case invalidPhoneNumber
    case invalidOTP
    case otpExpired
    case maxAttemptsExceeded
    case unknown(description: String)
    
    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The requested URL is invalid. Please contact support."
        case .invalidRequest:
            return "Unable to construct the server request."
        case .noInternetConnection:
            return "No internet connection detected. Please check your network and try again."
        case .timeout:
            return "The connection timed out. Please try again."
        case .serverError(let code, let message):
            if let message = message, !message.isEmpty {
                return message
            }
            return "Server responded with an error (Code: \(code))."
        case .decodingError(let desc):
            return "Failed to parse data from server: \(desc)"
        case .unauthorized:
            return "Session has expired or is unauthorized. Please verify your credentials."
        case .tokenExpired:
            return "Your session has expired. Please sign in again."
        case .rateLimitExceeded(let retryAfter):
            if let seconds = retryAfter {
                return "Too many attempts. Please try again in \(seconds) seconds."
            }
            return "Too many requests. Please wait before trying again."
        case .invalidPhoneNumber:
            return "The phone number entered is invalid."
        case .invalidOTP:
            return "The entered OTP code is incorrect. Please check and try again."
        case .otpExpired:
            return "The OTP code has expired. Please request a new one."
        case .maxAttemptsExceeded:
            return "Maximum verification attempts exceeded. Please try again later."
        case .unknown(let desc):
            return desc.isEmpty ? "An unexpected error occurred." : desc
        }
    }

    /// True when the error represents an expired token or HTTP 401 unauthorized response.
    public var isAuthenticationFailure: Bool {
        switch self {
        case .unauthorized, .tokenExpired:
            return true
        default:
            return false
        }
    }
}
