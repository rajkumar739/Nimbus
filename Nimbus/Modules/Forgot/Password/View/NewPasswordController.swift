//
//  NewPasswordController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 09/12/26.
//

import UIKit

class NewPasswordController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblSubtitle: UILabel!
    @IBOutlet weak var lblNewPassword: UILabel!
    @IBOutlet weak var lblConfirmPassword: UILabel!
    @IBOutlet weak var txtFieldNewPassword: UITextField!
    @IBOutlet weak var txtFieldConfirmPassword: UITextField!
    @IBOutlet weak var btnResetPassword: UIButton!

    // MARK: - Properties

    private weak var newPasswordToggleButton: UIButton?
    private weak var confirmPasswordToggleButton: UIButton?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        hideKeyboardWhenTappedAround()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        txtFieldNewPassword.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
        txtFieldConfirmPassword.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
        btnResetPassword.setCornerRadius(14)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            updateBorderStyle(for: txtFieldNewPassword)
            updateBorderStyle(for: txtFieldConfirmPassword)
        }
    }

    // MARK: - UI Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background

        lblTitle.text = "Create new password"
        lblTitle.font = AppFonts.title1
        lblTitle.textColor = AppColors.textPrimary
        lblTitle.numberOfLines = 0

        lblSubtitle.text = "Choose a password you haven’t used before."
        lblSubtitle.font = AppFonts.callout
        lblSubtitle.textColor = AppColors.textSecondary
        lblSubtitle.numberOfLines = 0

        configureFieldLabel(lblNewPassword, text: "New password")
        configureFieldLabel(lblConfirmPassword, text: "Confirm password")

        newPasswordToggleButton = configurePasswordField(
            txtFieldNewPassword,
            placeholder: "New password",
            returnKeyType: .next,
            toggleAction: #selector(toggleNewPasswordVisibility)
        )

        confirmPasswordToggleButton = configurePasswordField(
            txtFieldConfirmPassword,
            placeholder: "Confirm password",
            returnKeyType: .done,
            toggleAction: #selector(toggleConfirmPasswordVisibility)
        )

        btnResetPassword.setTitle("Reset password", for: .normal)
        btnResetPassword.titleLabel?.font = AppFonts.button
        btnResetPassword.setTitleColor(AppColors.textOnPrimary, for: .normal)
        btnResetPassword.backgroundColor = AppColors.royalBlue
        btnResetPassword.setCornerRadius(14)
    }

    private func configureFieldLabel(_ label: UILabel, text: String) {
        label.text = text
        label.font = AppFonts.custom(.semiBold, size: 14)
        label.textColor = AppColors.textSecondary
    }

    private func configurePasswordField(
        _ textField: UITextField,
        placeholder: String,
        returnKeyType: UIReturnKeyType,
        toggleAction: Selector
    ) -> UIButton {
        textField.borderStyle = .none
        textField.applyNimbusInputStyle(placeholder: placeholder, leftPadding: 16)
        textField.backgroundColor = AppColors.background
        textField.font = AppFonts.custom(.medium, size: 15)
        textField.tintColor = AppColors.royalBlue
        textField.isSecureTextEntry = true
        textField.textContentType = .newPassword
        textField.autocorrectionType = .no
        textField.autocapitalizationType = .none
        textField.returnKeyType = returnKeyType
        textField.delegate = self
        textField.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)

        let toggleButton = UIButton(type: .system)
        toggleButton.setTitle("Show", for: .normal)
        toggleButton.setTitleColor(AppColors.royalBlue, for: .normal)
        toggleButton.titleLabel?.font = AppFonts.buttonSmall
        toggleButton.frame = CGRect(x: 0, y: 0, width: 52, height: 36)
        toggleButton.addTarget(self, action: toggleAction, for: .touchUpInside)

        let container = UIView(frame: CGRect(x: 0, y: 0, width: 64, height: 36))
        toggleButton.center = CGPoint(x: 26, y: 18)
        container.addSubview(toggleButton)

        textField.rightView = container
        textField.rightViewMode = .always
        updateBorderStyle(for: textField)

        return toggleButton
    }

    private func updateBorderStyle(for textField: UITextField, isError: Bool = false) {
        if isError {
            textField.setBorder(width: 1.5, color: AppColors.borderError)
        } else if textField.isFirstResponder {
            textField.setBorder(width: 1.5, color: AppColors.borderFocused)
        } else {
            textField.setBorder(width: 1.0, color: AppColors.border)
        }
    }

    private func toggleSecureEntry(for textField: UITextField, button: UIButton?) {
        let currentText = textField.text
        let selectedRange = textField.selectedTextRange

        textField.isSecureTextEntry.toggle()
        if textField.isFirstResponder, let existingText = currentText {
            textField.text = nil
            textField.text = existingText
            if let range = selectedRange {
                textField.selectedTextRange = range
            }
        }

        let title = textField.isSecureTextEntry ? "Show" : "Hide"
        button?.setTitle(title, for: .normal)
    }

    // MARK: - Actions

    @objc private func toggleNewPasswordVisibility() {
        toggleSecureEntry(for: txtFieldNewPassword, button: newPasswordToggleButton)
    }

    @objc private func toggleConfirmPasswordVisibility() {
        toggleSecureEntry(for: txtFieldConfirmPassword, button: confirmPasswordToggleButton)
    }

    @objc private func textFieldDidChange(_ textField: UITextField) {
        updateBorderStyle(for: textField)
    }

    @IBAction func btnResetPasswordAction(_ sender: Any) {
        view.endEditing(true)

        let newPassword = (txtFieldNewPassword.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let confirmPassword = (txtFieldConfirmPassword.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        guard !newPassword.isEmpty else {
            updateBorderStyle(for: txtFieldNewPassword, isError: true)
            txtFieldNewPassword.shake()
            showAlert(title: "Missing Password", message: "Please enter a new password.") { [weak self] in
                self?.txtFieldNewPassword.becomeFirstResponder()
            }
            return
        }

        guard newPassword.count >= 6 else {
            updateBorderStyle(for: txtFieldNewPassword, isError: true)
            txtFieldNewPassword.shake()
            showAlert(title: "Weak Password", message: "Password must be at least 6 characters long.") { [weak self] in
                self?.txtFieldNewPassword.becomeFirstResponder()
            }
            return
        }

        guard !confirmPassword.isEmpty else {
            updateBorderStyle(for: txtFieldConfirmPassword, isError: true)
            txtFieldConfirmPassword.shake()
            showAlert(title: "Confirm Password", message: "Please confirm your new password.") { [weak self] in
                self?.txtFieldConfirmPassword.becomeFirstResponder()
            }
            return
        }

        guard newPassword == confirmPassword else {
            updateBorderStyle(for: txtFieldConfirmPassword, isError: true)
            txtFieldConfirmPassword.shake()
            showAlert(title: "Password Mismatch", message: "New password and confirm password do not match.") { [weak self] in
                self?.txtFieldConfirmPassword.becomeFirstResponder()
            }
            return
        }

        updateBorderStyle(for: txtFieldNewPassword)
        updateBorderStyle(for: txtFieldConfirmPassword)

        showAlert(title: "Password Updated", message: "Your password has been reset successfully.")
    }
}

// MARK: - UITextFieldDelegate

extension NewPasswordController: UITextFieldDelegate {

    func textFieldDidBeginEditing(_ textField: UITextField) {
        updateBorderStyle(for: textField)
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        updateBorderStyle(for: textField)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == txtFieldNewPassword {
            txtFieldConfirmPassword.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }
}
