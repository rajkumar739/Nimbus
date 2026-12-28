//
//  String+Extensions.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

public extension String {
    
    /// Filters string to only numeric digits
    var digitsOnly: String {
        return components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
    }
    
    /// Masks a phone number for privacy display (e.g., "+91 98765 43210" -> "+91 ••••• 43210")
    func maskedPhoneNumber() -> String {
        let digits = self.digitsOnly
        guard digits.count >= 4 else { return self }
        
        let lastFour = String(digits.suffix(4))
        return "•••••• " + lastFour
    }
}
