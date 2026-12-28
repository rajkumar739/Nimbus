//
//  OTPVerificationViewController.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// View controller responsible for OTP code entry, countdown timer, resending, and verification.
/// Follows MVVM architecture with 100% programmatic Auto Layout UI.
public final class OTPVerificationViewController: UIViewController {
    
    // MARK: - ViewModel
    
    private let viewModel: OTPVerificationViewModelProtocol
    
    // MARK: - UI Components
    
    private let scrollView: UIScrollView = {
        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = false
        scroll.keyboardDismissMode = .interactive
        scroll.translatesAutoresizingMaskIntoConstraints = false
        return scroll
    }()
    
    private let contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    // Custom Navigation Bar Header
    private let backButton: UIButton = {
        let btn = UIButton(type: .system)
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
            btn.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
        } else {
            btn.setTitle("<", for: .normal)
        }
        btn.tintColor = AppColors.textPrimary
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()
    
    // Badge Icon
    private let iconBadgeView: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.tealTint
        view.setCornerRadius(28)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private let iconImageView: UIImageView = {
        let iv = UIImageView()
        iv.tintColor = AppColors.tealAccent
        iv.contentMode = .scaleAspectFit
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 26, weight: .semibold)
            iv.image = UIImage(systemName: "lock.shield", withConfiguration: config)
        }
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()
    
    // Typography
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = AppConstants.Strings.otpTitle
        label.font = AppFonts.largeTitle
        label.textColor = AppColors.textPrimary
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let subtitleStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    
    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.body
        label.textColor = AppColors.textSecondary
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let editNumberButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle(AppConstants.Strings.editNumber, for: .normal)
        btn.titleLabel?.font = AppFonts.subheadlineMedium
        btn.setTitleColor(AppColors.royalBlue, for: .normal)
        btn.setContentHuggingPriority(.required, for: .horizontal)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()
    
    // OTP Boxes Component
    private let otpInputView: OTPInputView = {
        let otp = OTPInputView(digitCount: AppConstants.Verification.otpLength)
        otp.translatesAutoresizingMaskIntoConstraints = false
        return otp
    }()
    
    // Error Label
    private let errorLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.footnote
        label.textColor = AppColors.error
        label.textAlignment = .center
        label.numberOfLines = 0
        label.alpha = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    // Timer & Resend Controls Stack
    private let resendStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    
    private let timerPrefixLabel: UILabel = {
        let label = UILabel()
        label.text = AppConstants.Strings.didNotReceiveCode
        label.font = AppFonts.subheadline
        label.textColor = AppColors.textSecondary
        return label
    }()
    
    private let timerLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.subheadlineMedium
        label.textColor = AppColors.royalBlue
        return label
    }()
    
    private let resendButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle(AppConstants.Strings.resendCode, for: .normal)
        btn.titleLabel?.font = AppFonts.subheadlineMedium
        btn.setTitleColor(AppColors.royalBlue, for: .normal)
        btn.setTitleColor(AppColors.buttonDisabledTitle, for: .disabled)
        btn.isEnabled = false
        return btn
    }()
    
    // Verify CTA Button
    private let verifyButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle(AppConstants.Strings.verifyButton, for: .normal)
        btn.titleLabel?.font = AppFonts.button
        btn.setTitleColor(AppColors.textOnPrimary, for: .normal)
        btn.backgroundColor = AppColors.buttonDisabled
        btn.isEnabled = false
        btn.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
        btn.addShadow(color: AppColors.royalBlue, opacity: 0.15, offset: CGSize(width: 0, height: 4), radius: 8)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()
    
    private var loadingHUD: LoadingView?
    
    // MARK: - Initializer
    
    public init(viewModel: OTPVerificationViewModelProtocol) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented. Use programmatic init(viewModel:).")
    }
    
    // MARK: - Lifecycle
    
    override public func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupConstraints()
        setupActions()
        setupBindings()
        updateSubtitleText()
        hideKeyboardWhenTappedAround()
    }
    
    override public func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        viewModel.startCountdown()
    }
    
    override public func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        otpInputView.focusFirstField()
    }
    
    override public func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.stopCountdown()
    }
    
    // MARK: - UI Setup & Constraints
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        iconBadgeView.addSubview(iconImageView)
        
        subtitleStackView.addArrangedSubview(subtitleLabel)
        subtitleStackView.addArrangedSubview(editNumberButton)
        
        resendStackView.addArrangedSubview(timerPrefixLabel)
        resendStackView.addArrangedSubview(timerLabel)
        resendStackView.addArrangedSubview(resendButton)
        
        contentView.addSubviews(
            backButton,
            iconBadgeView,
            titleLabel,
            subtitleStackView,
            otpInputView,
            errorLabel,
            resendStackView,
            verifyButton
        )
    }
    
    private func setupConstraints() {
        let padding = AppConstants.UI.horizontalPadding
        
        NSLayoutConstraint.activate([
            // ScrollView
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            // ContentView
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            
            // Back Button
            backButton.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            backButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            backButton.widthAnchor.constraint(equalToConstant: 40),
            backButton.heightAnchor.constraint(equalToConstant: 40),
            
            // Badge Icon
            iconBadgeView.topAnchor.constraint(equalTo: backButton.bottomAnchor, constant: 16),
            iconBadgeView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            iconBadgeView.widthAnchor.constraint(equalToConstant: 56),
            iconBadgeView.heightAnchor.constraint(equalToConstant: 56),
            
            iconImageView.centerXAnchor.constraint(equalTo: iconBadgeView.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconBadgeView.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 28),
            iconImageView.heightAnchor.constraint(equalToConstant: 28),
            
            // Title & Subtitle
            titleLabel.topAnchor.constraint(equalTo: iconBadgeView.bottomAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            
            subtitleStackView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            subtitleStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            subtitleStackView.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor, constant: -padding),
            
            // OTP Input Boxes
            otpInputView.topAnchor.constraint(equalTo: subtitleStackView.bottomAnchor, constant: 36),
            otpInputView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            otpInputView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            
            // Error Label
            errorLabel.topAnchor.constraint(equalTo: otpInputView.bottomAnchor, constant: 14),
            errorLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            errorLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            
            // Resend Stack View
            resendStackView.topAnchor.constraint(equalTo: errorLabel.bottomAnchor, constant: 24),
            resendStackView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            
            // Verify CTA Button
            verifyButton.topAnchor.constraint(equalTo: resendStackView.bottomAnchor, constant: 28),
            verifyButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            verifyButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            verifyButton.heightAnchor.constraint(equalToConstant: AppConstants.UI.primaryButtonHeight),
            verifyButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -32)
        ])
    }
    
    // MARK: - Actions
    
    private func setupActions() {
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        editNumberButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        resendButton.addTarget(self, action: #selector(resendTapped), for: .touchUpInside)
        verifyButton.addTarget(self, action: #selector(verifyTapped), for: .touchUpInside)
        
        // OTP Input View Listeners
        otpInputView.onOTPChanged = { [weak self] currentText in
            guard let self = self else { return }
            self.clearError()
            for (i, char) in currentText.enumerated() {
                self.viewModel.updateDigit(String(char), at: i)
            }
            if currentText.count < self.viewModel.otpLength {
                for i in currentText.count..<self.viewModel.otpLength {
                    self.viewModel.updateDigit("", at: i)
                }
            }
        }
        
        otpInputView.onOTPComplete = { [weak self] fullCode in
            guard let self = self else { return }
            self.viewModel.autofillOTP(fullCode)
            // Trigger auto verification when all 6 digits entered
            self.viewModel.verifyOTP()
        }
    }
    
    @objc private func backTapped() {
        view.endEditing(true)
        viewModel.changePhoneNumber()
    }
    
    @objc private func resendTapped() {
        view.endEditing(true)
        viewModel.resendOTP()
    }
    
    @objc private func verifyTapped() {
        view.endEditing(true)
        viewModel.verifyOTP()
    }
    
    // MARK: - MVVM Bindings
    
    private func setupBindings() {
        // Completion state binding for Verify button
        viewModel.onOTPCompletionStateChanged = { [weak self] isComplete in
            guard let self = self else { return }
            self.verifyButton.isEnabled = isComplete
            UIView.animate(withDuration: 0.25) {
                if isComplete {
                    self.verifyButton.backgroundColor = AppColors.buttonPrimary
                    self.verifyButton.setTitleColor(AppColors.textOnPrimary, for: .normal)
                } else {
                    self.verifyButton.backgroundColor = AppColors.buttonDisabled
                    self.verifyButton.setTitleColor(AppColors.buttonDisabledTitle, for: .normal)
                }
            }
        }
        
        // Timer tick binding
        viewModel.onTimerTick = { [weak self] timeString, canResend in
            guard let self = self else { return }
            self.timerLabel.text = timeString
            self.timerLabel.isHidden = canResend
            self.timerPrefixLabel.isHidden = !canResend
            self.resendButton.isHidden = !canResend
            self.resendButton.isEnabled = canResend
        }
        
        // Loading state
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                self.showLoading(message: "Verifying code...")
                self.verifyButton.isEnabled = false
            } else {
                self.hideLoading()
                self.verifyButton.isEnabled = self.viewModel.isOTPComplete
            }
        }
        
        // Error handling
        viewModel.onErrorOccurred = { [weak self] message in
            guard let self = self else { return }
            self.showError(message)
        }
        
        // Clear digits on error
        viewModel.onClearDigits = { [weak self] in
            guard let self = self else { return }
            self.otpInputView.clearAll()
        }
        
        // Verification success
        viewModel.onVerificationSuccess = { [weak self] response in
            guard let self = self else { return }
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }
    }
    
    // MARK: - Helpers
    
    private func updateSubtitleText() {
        subtitleLabel.text = AppConstants.Strings.otpSubtitlePrefix + viewModel.formattedMaskedNumber
    }
    
    private func showError(_ message: String) {
        errorLabel.text = message
        otpInputView.shake()
        UIView.animate(withDuration: 0.25) {
            self.errorLabel.alpha = 1.0
        }
    }
    
    private func clearError() {
        guard errorLabel.alpha > 0 else { return }
        UIView.animate(withDuration: 0.2) {
            self.errorLabel.alpha = 0
        }
    }
    
    private func showLoading(message: String) {
        if loadingHUD == nil {
            let hud = LoadingView(message: message)
            view.addSubview(hud)
            hud.pinToEdges(of: view)
            hud.start()
            loadingHUD = hud
        }
    }
    
    private func hideLoading() {
        loadingHUD?.stop()
        loadingHUD = nil
    }
}
