//
//  OTPInputView.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

// MARK: - Backspace-detecting UITextField Subclass

public protocol OTPTextFieldDelegate: AnyObject {
    func otpTextFieldDidPressBackspace(_ textField: OTPTextField)
}

public final class OTPTextField: UITextField {
    public weak var backspaceDelegate: OTPTextFieldDelegate?
    public var index: Int = 0
    
    override public func deleteBackward() {
        super.deleteBackward()
        backspaceDelegate?.otpTextFieldDidPressBackspace(self)
    }
}

// MARK: - OTPInputView Component

public final class OTPInputView: UIView, UITextFieldDelegate, OTPTextFieldDelegate {
    
    // MARK: - Callbacks
    
    public var onOTPChanged: ((String) -> Void)?
    public var onOTPComplete: ((String) -> Void)?
    
    // MARK: - Properties
    
    private let digitCount: Int
    private var textFields: [OTPTextField] = []
    
    public var currentOTP: String {
        return textFields.compactMap { $0.text }.joined()
    }
    
    // MARK: - UI Container Stack
    
    private let stackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .fill
        stack.distribution = .fillEqually
        stack.spacing = AppConstants.UI.otpBoxSpacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    
    // MARK: - Initialization
    
    public init(digitCount: Int = AppConstants.Verification.otpLength) {
        self.digitCount = digitCount
        super.init(frame: .zero)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        self.digitCount = AppConstants.Verification.otpLength
        super.init(coder: coder)
        setupView()
    }
    
    // MARK: - Setup
    
    private func setupView() {
        addSubview(stackView)
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stackView.heightAnchor.constraint(equalToConstant: AppConstants.UI.otpBoxHeight)
        ])
        
        for i in 0..<digitCount {
            let textField = createDigitTextField(index: i)
            textFields.append(textField)
            stackView.addArrangedSubview(textField)
        }
    }
    
    private func createDigitTextField(index: Int) -> OTPTextField {
        let field = OTPTextField()
        field.index = index
        field.delegate = self
        field.backspaceDelegate = self
        field.textAlignment = .center
        field.font = AppFonts.otpDigit
        field.textColor = AppColors.textPrimary
        field.backgroundColor = AppColors.otpBoxBackground
        field.keyboardType = .numberPad
        field.textContentType = .oneTimeCode
        field.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
        field.setBorder(width: 1.5, color: AppColors.otpBoxBorder)
        field.translatesAutoresizingMaskIntoConstraints = false
        
        field.addTarget(self, action: #selector(textDidChange(_:)), for: .editingChanged)
        return field
    }
    
    // MARK: - Public Actions
    
    public func focusFirstField() {
        textFields.first?.becomeFirstResponder()
    }
    
    public func clearAll() {
        for field in textFields {
            field.text = ""
            field.setBorder(width: 1.5, color: AppColors.otpBoxBorder)
        }
        textFields.first?.becomeFirstResponder()
        onOTPChanged?(currentOTP)
    }
    
    public func setOTP(_ code: String) {
        let digits = code.digitsOnly
        for (i, field) in textFields.enumerated() {
            if i < digits.count {
                let digitChar = String(digits[digits.index(digits.startIndex, offsetBy: i)])
                field.text = digitChar
                field.setBorder(width: 1.5, color: AppColors.otpBoxBorderFilled)
            } else {
                field.text = ""
                field.setBorder(width: 1.5, color: AppColors.otpBoxBorder)
            }
        }
        onOTPChanged?(currentOTP)
        if currentOTP.count == digitCount {
            onOTPComplete?(currentOTP)
        }
    }
    
    // MARK: - UITextFieldDelegate & Text Handling
    
    @objc private func textDidChange(_ textField: OTPTextField) {
        guard let text = textField.text else { return }
        
        // Handle paste or auto-fill of multiple digits
        if text.count > 1 {
            let digits = text.digitsOnly
            setOTP(digits)
            if digits.count >= digitCount {
                textFields.last?.resignFirstResponder()
            } else if digits.count < digitCount {
                textFields[digits.count].becomeFirstResponder()
            }
            return
        }
        
        // Single digit input
        if !text.isEmpty {
            textField.setBorder(width: 1.5, color: AppColors.otpBoxBorderFilled)
            let nextIndex = textField.index + 1
            if nextIndex < digitCount {
                textFields[nextIndex].becomeFirstResponder()
            } else {
                textField.resignFirstResponder()
            }
        } else {
            textField.setBorder(width: 1.5, color: AppColors.otpBoxBorderActive)
        }
        
        onOTPChanged?(currentOTP)
        if currentOTP.count == digitCount {
            onOTPComplete?(currentOTP)
        }
    }
    
    public func textFieldDidBeginEditing(_ textField: UITextField) {
        guard let otpField = textField as? OTPTextField else { return }
        otpField.setBorder(width: 2.0, color: AppColors.otpBoxBorderActive)
        otpField.backgroundColor = AppColors.surface
    }
    
    public func textFieldDidEndEditing(_ textField: UITextField) {
        guard let otpField = textField as? OTPTextField else { return }
        if let text = otpField.text, !text.isEmpty {
            otpField.setBorder(width: 1.5, color: AppColors.otpBoxBorderFilled)
        } else {
            otpField.setBorder(width: 1.5, color: AppColors.otpBoxBorder)
        }
        otpField.backgroundColor = AppColors.otpBoxBackground
    }
    
    public func textField(
        _ textField: UITextField,
        shouldChangeCharactersIn range: NSRange,
        replacementString string: String
    ) -> Bool {
        // Allow backspace
        if string.isEmpty { return true }
        
        // Only allow numbers
        let allowed = CharacterSet.decimalDigits
        let characterSet = CharacterSet(charactersIn: string)
        guard allowed.isSuperset(of: characterSet) else { return false }
        
        // If pasting multiple digits
        if string.count > 1 {
            setOTP(string)
            return false
        }
        
        // Replace current text
        textField.text = string
        textDidChange(textField as! OTPTextField)
        return false
    }
    
    // MARK: - Backspace Delegate
    
    public func otpTextFieldDidPressBackspace(_ textField: OTPTextField) {
        if textField.text?.isEmpty ?? true {
            let prevIndex = textField.index - 1
            if prevIndex >= 0 {
                let prevField = textFields[prevIndex]
                prevField.text = ""
                prevField.becomeFirstResponder()
                prevField.setBorder(width: 2.0, color: AppColors.otpBoxBorderActive)
            }
        }
        onOTPChanged?(currentOTP)
    }
}
