//
//  PhoneNumberValidator.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

/// Utility responsible for validating and sanitizing phone numbers according to standard mobile telecommunication rules.
public final class PhoneNumberValidator {
    
    public static func isValid(countryCode: String, phoneNumber: String) -> Bool {
        let digits = phoneNumber.digitsOnly
        
        // Country specific validation
        switch countryCode {
        case "+91":
            // Indian mobile numbers must be 10 digits starting with 6, 7, 8, or 9
            guard digits.count == 10 else { return false }
            let regex = "^[6-9]\\d{9}$"
            return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: digits)
            
        case "+1":
            // North American numbering plan (10 digits)
            guard digits.count == 10 else { return false }
            let regex = "^[2-9]\\d{2}[2-9]\\d{6}$"
            return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: digits)
            
        default:
            // International standard: E.164 (7 to 15 digits)
            return digits.count >= AppConstants.Verification.minPhoneNumberLength &&
                   digits.count <= AppConstants.Verification.maxPhoneNumberLength
        }
    }
    
    /// Formats a phone number with clean spacing
    public static func format(phoneNumber: String, countryCode: String) -> String {
        let digits = phoneNumber.digitsOnly
        
        if countryCode == "+91" && digits.count == 10 {
            let part1 = digits.prefix(5)
            let part2 = digits.suffix(5)
            return "\(part1) \(part2)"
        }
        
        if countryCode == "+1" && digits.count == 10 {
            let area = digits.prefix(3)
            let midIndex = digits.index(digits.startIndex, offsetBy: 3)
            let endIndex = digits.index(digits.startIndex, offsetBy: 6)
            let mid = digits[midIndex..<endIndex]
            let last = digits.suffix(4)
            return "(\(area)) \(mid)-\(last)"
        }
        
        return digits
    }
}
