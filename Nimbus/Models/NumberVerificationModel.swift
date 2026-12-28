//
//  NumberVerificationModel.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

// MARK: - Country Code Model

public struct CountryCode: Codable, Equatable, Hashable {
    public let name: String
    public let dialCode: String
    public let code: String
    public let flag: String
    
    public init(name: String, dialCode: String, code: String, flag: String) {
        self.name = name
        self.dialCode = dialCode
        self.code = code
        self.flag = flag
    }
    
    /// Curated list of popular country codes
    public static let supportedCountries: [CountryCode] = [
        CountryCode(name: "India", dialCode: "+91", code: "IN", flag: "🇮🇳"),
        CountryCode(name: "United States", dialCode: "+1", code: "US", flag: "🇺🇸"),
        CountryCode(name: "United Kingdom", dialCode: "+44", code: "GB", flag: "🇬🇧"),
        CountryCode(name: "United Arab Emirates", dialCode: "+971", code: "AE", flag: "🇦🇪"),
        CountryCode(name: "Canada", dialCode: "+1", code: "CA", flag: "🇨🇦"),
        CountryCode(name: "Australia", dialCode: "+61", code: "AU", flag: "🇦🇺"),
        CountryCode(name: "Germany", dialCode: "+49", code: "DE", flag: "🇩🇪"),
        CountryCode(name: "Singapore", dialCode: "+65", code: "SG", flag: "🇸🇬"),
        CountryCode(name: "Saudi Arabia", dialCode: "+966", code: "SA", flag: "🇸🇦")
    ]
    
    public static var `default`: CountryCode {
        return supportedCountries[0] // India (+91)
    }
}

// MARK: - Send OTP Request & Response

public struct SendOTPRequest: Codable, Equatable {
    public let countryCode: String
    public let phoneNumber: String
    public let deviceId: String?
    
    public init(countryCode: String, phoneNumber: String, deviceId: String? = nil) {
        self.countryCode = countryCode
        self.phoneNumber = phoneNumber
        self.deviceId = deviceId
    }
}

public struct SendOTPResponse: Codable, Equatable {
    public let success: Bool
    public let message: String
    public let verificationId: String?
    public let expiresIn: Int?
    public let resendCooldown: Int?
    
    public init(
        success: Bool,
        message: String,
        verificationId: String? = nil,
        expiresIn: Int? = 300,
        resendCooldown: Int? = 60
    ) {
        self.success = success
        self.message = message
        self.verificationId = verificationId
        self.expiresIn = expiresIn
        self.resendCooldown = resendCooldown
    }
}

// MARK: - Verify OTP Request & Response

public struct VerifyOTPRequest: Codable, Equatable {
    public let countryCode: String
    public let phoneNumber: String
    public let otp: String
    public let verificationId: String?
    
    public init(
        countryCode: String,
        phoneNumber: String,
        otp: String,
        verificationId: String? = nil
    ) {
        self.countryCode = countryCode
        self.phoneNumber = phoneNumber
        self.otp = otp
        self.verificationId = verificationId
    }
}

public struct VerifyOTPResponse: Codable, Equatable {
    public let success: Bool
    public let message: String
    public let token: String?
    public let isNewUser: Bool?
    public let user: UserProfile?
    
    public init(
        success: Bool,
        message: String,
        token: String? = nil,
        isNewUser: Bool? = false,
        user: UserProfile? = nil
    ) {
        self.success = success
        self.message = message
        self.token = token
        self.isNewUser = isNewUser
        self.user = user
    }
}

// MARK: - Resend OTP Request & Response

public struct ResendOTPRequest: Codable, Equatable {
    public let countryCode: String
    public let phoneNumber: String
    public let verificationId: String?
    
    public init(countryCode: String, phoneNumber: String, verificationId: String? = nil) {
        self.countryCode = countryCode
        self.phoneNumber = phoneNumber
        self.verificationId = verificationId
    }
}

public struct ResendOTPResponse: Codable, Equatable {
    public let success: Bool
    public let message: String
    public let verificationId: String?
    public let expiresIn: Int?
    
    public init(
        success: Bool,
        message: String,
        verificationId: String? = nil,
        expiresIn: Int? = 300
    ) {
        self.success = success
        self.message = message
        self.verificationId = verificationId
        self.expiresIn = expiresIn
    }
}

// MARK: - User Profile

public struct UserProfile: Codable, Equatable {
    public let id: String
    public let name: String?
    public let phoneNumber: String
    public let email: String?
    
    public init(id: String, name: String? = nil, phoneNumber: String, email: String? = nil) {
        self.id = id
        self.name = name
        self.phoneNumber = phoneNumber
        self.email = email
    }
}
