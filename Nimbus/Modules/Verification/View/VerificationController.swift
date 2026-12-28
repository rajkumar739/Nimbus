//
//  VerificationController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 08/12/26.
//

import UIKit

class VerificationController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var btnBack: UIButton!
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblNumber: UILabel!
    @IBOutlet weak var otpStackView: UIStackView!
    @IBOutlet var otpTextFields: [UITextField]!
    @IBOutlet weak var btnVerify: UIButton!
    @IBOutlet weak var btnResendOTP: UIButton!

    // MARK: - Public Properties

    /// Optional masked phone number passed from the previous screen (e.g. "+91 ••••••3210").
    var maskedPhoneNumber: String?

    /// Callback invoked with the 6-digit OTP when the user taps "Verify and continue" with a valid code.
    var onVerifySuccess: ((String) -> Void)?

    // MARK: - Private Properties

    private let resendCooldownSeconds = 30
    private var remainingSeconds = 30
    private var countdownTimer: Timer?
    private var sortedOTPFields: [OTPTextField] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupOTPFields()
        startResendTimer()
        hideKeyboardWhenTappedAround()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        sortedOTPFields.first?.becomeFirstResponder()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopResendTimer()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            sortedOTPFields.forEach { updateBorderStyle(for: $0) }
        }
    }

    deinit {
        stopResendTimer()
    }

    // MARK: - UI Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background

        // Back Button
        btnBack.backgroundColor = AppColors.cardSurface
        btnBack.tintColor = AppColors.textPrimary
        btnBack.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
            btnBack.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
        }

        // Title & Subtitle
        lblTitle.text = "Verify OTP"
        lblTitle.font = AppFonts.title1
        lblTitle.textColor = AppColors.textPrimary

        lblNumber.font = AppFonts.callout
        lblNumber.textColor = AppColors.textSecondary
        lblNumber.numberOfLines = 0
        if let maskedPhoneNumber = maskedPhoneNumber, !maskedPhoneNumber.isEmpty {
            lblNumber.text = "Enter the 6-digit code sent to \(maskedPhoneNumber)"
        }

        // Primary CTA Button
        btnVerify.setTitle("Verify and continue", for: .normal)
        btnVerify.titleLabel?.font = AppFonts.custom(.semiBold, size: 17)
        btnVerify.setTitleColor(AppColors.textOnPrimary, for: .normal)
        btnVerify.backgroundColor = AppColors.royalBlue
        btnVerify.setCornerRadius(14)

        // Resend OTP Button
        btnResendOTP.setTitleColor(AppColors.textSecondary, for: .disabled)
        btnResendOTP.titleLabel?.font = AppFonts.custom(.medium, size: 15)
        updateResendButtonUI()
    }

    private func setupOTPFields() {
        sortedOTPFields = otpTextFields
            .sorted { $0.tag < $1.tag }
            .compactMap { $0 as? OTPTextField }

        for (index, field) in sortedOTPFields.enumerated() {
            field.index = index
            field.borderStyle = .none
            field.backgroundColor = AppColors.background
            field.textColor = AppColors.textPrimary
            field.tintColor = AppColors.royalBlue
            field.font = AppFonts.custom(.bold, size: 22)
            field.textAlignment = .center
            field.keyboardType = .numberPad
            field.textContentType = .oneTimeCode
            field.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
            field.setBorder(width: 1.5, color: AppColors.border)
            field.delegate = self
            field.backspaceDelegate = self
            field.addTarget(self, action: #selector(otpTextDidChange(_:)), for: .editingChanged)
        }
    }

    // MARK: - OTP Helpers

    private var currentOTP: String {
        sortedOTPFields.compactMap { $0.text }.joined()
    }

    private func updateBorderStyle(for textField: OTPTextField, isError: Bool = false) {
        if isError {
            textField.setBorder(width: 1.5, color: AppColors.borderError)
        } else if textField.isFirstResponder {
            textField.setBorder(width: 1.8, color: AppColors.royalBlue)
        } else if let text = textField.text, !text.isEmpty {
            textField.setBorder(width: 1.5, color: AppColors.otpBoxBorderFilled)
        } else {
            textField.setBorder(width: 1.5, color: AppColors.border)
        }
    }

    private func fillOTP(_ code: String) {
        let digits = code.digitsOnly
        for (index, field) in sortedOTPFields.enumerated() {
            if index < digits.count {
                let charIndex = digits.index(digits.startIndex, offsetBy: index)
                field.text = String(digits[charIndex])
            } else {
                field.text = ""
            }
            updateBorderStyle(for: field)
        }

        if digits.count >= sortedOTPFields.count {
            view.endEditing(true)
        } else if digits.count < sortedOTPFields.count {
            sortedOTPFields[digits.count].becomeFirstResponder()
        }
    }

    @objc private func otpTextDidChange(_ textField: OTPTextField) {
        let text = textField.text ?? ""
        if text.count > 1 {
            fillOTP(text)
            return
        }

        if !text.isEmpty {
            let nextIndex = textField.index + 1
            if nextIndex < sortedOTPFields.count {
                sortedOTPFields[nextIndex].becomeFirstResponder()
            } else {
                textField.resignFirstResponder()
            }
        }
        updateBorderStyle(for: textField)
    }

    // MARK: - Resend Countdown

    private func startResendTimer() {
        stopResendTimer()
        remainingSeconds = resendCooldownSeconds
        updateResendButtonUI()

        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.remainingSeconds > 0 {
                self.remainingSeconds -= 1
                self.updateResendButtonUI()
            } else {
                self.stopResendTimer()
            }
        }
    }

    private func stopResendTimer() {
        countdownTimer?.invalidate()
        countdownTimer = nil
    }

    private func updateResendButtonUI() {
        if remainingSeconds > 0 {
            let minutes = remainingSeconds / 60
            let seconds = remainingSeconds % 60
            let title = String(format: "Resend OTP in %d:%02d", minutes, seconds)
            UIView.performWithoutAnimation {
                btnResendOTP.setTitle(title, for: .normal)
                btnResendOTP.setTitleColor(AppColors.textSecondary, for: .normal)
                btnResendOTP.titleLabel?.font = AppFonts.custom(.medium, size: 15)
                btnResendOTP.layoutIfNeeded()
            }
            btnResendOTP.isEnabled = false
        } else {
            UIView.performWithoutAnimation {
                btnResendOTP.setTitle("Resend OTP", for: .normal)
                btnResendOTP.setTitleColor(AppColors.royalBlue, for: .normal)
                btnResendOTP.titleLabel?.font = AppFonts.custom(.semiBold, size: 15)
                btnResendOTP.layoutIfNeeded()
            }
            btnResendOTP.isEnabled = true
        }
    }

    // MARK: - Actions

    @IBAction func btnVerifyAction(_ sender: Any) {
        let code = currentOTP
        guard code.count == sortedOTPFields.count else {
            otpStackView.shake()
            for field in sortedOTPFields where (field.text ?? "").isEmpty {
                updateBorderStyle(for: field, isError: true)
            }
            if let firstEmpty = sortedOTPFields.first(where: { ($0.text ?? "").isEmpty }) {
                firstEmpty.becomeFirstResponder()
            }
            return
        }

        view.endEditing(true)
        onVerifySuccess?(code)
        navigateToMainTabBar()
    }

    private func navigateToMainTabBar() {
        let tabBarController = MainTabBarController()
        let window = view.window ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }

        if let window = window {
            UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve) {
                window.rootViewController = tabBarController
            }
            window.makeKeyAndVisible()
        } else if let navigationController = navigationController {
            navigationController.setViewControllers([tabBarController], animated: true)
        } else {
            tabBarController.modalPresentationStyle = .fullScreen
            present(tabBarController, animated: true)
        }
    }

    @IBAction func btnResendOTPAction(_ sender: Any) {
        sortedOTPFields.forEach {
            $0.text = ""
            updateBorderStyle(for: $0)
        }
        sortedOTPFields.first?.becomeFirstResponder()
        startResendTimer()
    }

    @IBAction func btnBackAction(_ sender: Any) {
        view.endEditing(true)
        if let navigationController = navigationController {
            navigationController.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }
}

// MARK: - UITextFieldDelegate & OTPTextFieldDelegate

extension VerificationController: UITextFieldDelegate, OTPTextFieldDelegate {

    func textFieldDidBeginEditing(_ textField: UITextField) {
        guard let otpField = textField as? OTPTextField else { return }
        updateBorderStyle(for: otpField)
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        guard let otpField = textField as? OTPTextField else { return }
        updateBorderStyle(for: otpField)
    }

    func textField(
        _ textField: UITextField,
        shouldChangeCharactersIn range: NSRange,
        replacementString string: String
    ) -> Bool {
        if string.isEmpty {
            return true
        }

        let allowed = CharacterSet.decimalDigits
        guard allowed.isSuperset(of: CharacterSet(charactersIn: string)) else {
            return false
        }

        if string.count > 1 {
            fillOTP(string)
            return false
        }

        textField.text = string
        if let otpField = textField as? OTPTextField {
            otpTextDidChange(otpField)
        }
        return false
    }

    func otpTextFieldDidPressBackspace(_ textField: OTPTextField) {
        if textField.text?.isEmpty ?? true {
            let prevIndex = textField.index - 1
            if prevIndex >= 0 {
                let prevField = sortedOTPFields[prevIndex]
                prevField.text = ""
                prevField.becomeFirstResponder()
                updateBorderStyle(for: prevField)
            }
        }
        updateBorderStyle(for: textField)
    }
}
