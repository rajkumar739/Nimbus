//
//  UITextField+Extensions.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

public extension UITextField {
    
    /// Adds horizontal padding inside the textfield
    func setLeftPaddingPoints(_ amount: CGFloat) {
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: amount, height: self.frame.size.height))
        self.leftView = paddingView
        self.leftViewMode = .always
    }
    
    func setRightPaddingPoints(_ amount: CGFloat) {
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: amount, height: self.frame.size.height))
        self.rightView = paddingView
        self.rightViewMode = .always
    }
    
    /// Sets the placeholder text and color
    func setPlaceholder(_ text: String, color: UIColor) {
        self.attributedPlaceholder = NSAttributedString(
            string: text,
            attributes: [NSAttributedString.Key.foregroundColor: color]
        )
    }
    
    /// Applies standard Nimbus input field styling using AppColors and AppFonts
    func applyNimbusInputStyle(placeholder: String? = nil, leftPadding: CGFloat = 12) {
        backgroundColor = AppColors.surface
        textColor = AppColors.textPrimary
        font = AppFonts.subheadlineMedium
        setCornerRadius(12)
        setBorder(width: 1, color: AppColors.border)
        setLeftPaddingPoints(leftPadding)
        if let placeholder = placeholder {
            setPlaceholder(placeholder, color: AppColors.textPlaceholder)
        }
    }
}
