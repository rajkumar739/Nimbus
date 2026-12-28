//
//  NumberVerificationViewController.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// View controller responsible for collecting user phone number and country code.
/// Follows MVVM architecture with 100% programmatic Auto Layout UI.
public final class NumberVerificationViewController: UIViewController {
    
    // MARK: - ViewModel
    
    private let viewModel: NumberVerificationViewModelProtocol
    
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
    
    // Header Badge Icon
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
            iv.image = UIImage(systemName: "phone.badge.checkmark", withConfiguration: config)
        }
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()
    
    // Typography
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = AppConstants.Strings.verificationTitle
        label.font = AppFonts.largeTitle
        label.textColor = AppColors.textPrimary
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.text = AppConstants.Strings.verificationSubtitle
        label.font = AppFonts.body
        label.textColor = AppColors.textSecondary
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    // Phone Input Container
    private let phoneInputContainer: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.surface
        view.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
        view.setBorder(width: 1.5, color: AppColors.border)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    // Country Code Picker Button
    private let countryCodeButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.titleLabel?.font = AppFonts.countryCode
        btn.setTitleColor(AppColors.textPrimary, for: .normal)
        btn.setContentHuggingPriority(.required, for: .horizontal)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()
    
    private let countrySeparatorView: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.border
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    // Phone Number Text Field
    private let phoneTextField: UITextField = {
        let tf = UITextField()
        tf.font = AppFonts.phoneInput
        tf.textColor = AppColors.textPrimary
        tf.keyboardType = .phonePad
        tf.textContentType = .telephoneNumber
        tf.clearButtonMode = .whileEditing
        tf.setPlaceholder(AppConstants.Strings.phonePlaceholder, color: AppColors.textPlaceholder)
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }()
    
    // Error Message Banner
    private let errorLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.footnote
        label.textColor = AppColors.error
        label.numberOfLines = 0
        label.alpha = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    // Primary Action Button
    private let sendCodeButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle(AppConstants.Strings.sendCodeButton, for: .normal)
        btn.titleLabel?.font = AppFonts.button
        btn.setTitleColor(AppColors.textOnPrimary, for: .normal)
        btn.backgroundColor = AppColors.buttonDisabled
        btn.isEnabled = false
        btn.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
        btn.addShadow(color: AppColors.royalBlue, opacity: 0.15, offset: CGSize(width: 0, height: 4), radius: 8)
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()
    
    private let termsNoticeLabel: UILabel = {
        let label = UILabel()
        label.text = AppConstants.Strings.termsNotice
        label.font = AppFonts.caption
        label.textColor = AppColors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private var loadingHUD: LoadingView?
    
    // MARK: - Initializer
    
    public init(viewModel: NumberVerificationViewModelProtocol) {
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
        updateCountryButtonUI()
        hideKeyboardWhenTappedAround()
    }
    
    override public func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }
    
    // MARK: - UI Setup & Constraints
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        iconBadgeView.addSubview(iconImageView)
        
        phoneInputContainer.addSubviews(
            countryCodeButton,
            countrySeparatorView,
            phoneTextField
        )
        
        contentView.addSubviews(
            iconBadgeView,
            titleLabel,
            subtitleLabel,
            phoneInputContainer,
            errorLabel,
            sendCodeButton,
            termsNoticeLabel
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
            
            // Badge Icon
            iconBadgeView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 28),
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
            
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            
            // Phone Container
            phoneInputContainer.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 32),
            phoneInputContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            phoneInputContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            phoneInputContainer.heightAnchor.constraint(equalToConstant: AppConstants.UI.inputFieldHeight),
            
            // Country Code Inside Container
            countryCodeButton.leadingAnchor.constraint(equalTo: phoneInputContainer.leadingAnchor, constant: 14),
            countryCodeButton.centerYAnchor.constraint(equalTo: phoneInputContainer.centerYAnchor),
            
            countrySeparatorView.leadingAnchor.constraint(equalTo: countryCodeButton.trailingAnchor, constant: 10),
            countrySeparatorView.centerYAnchor.constraint(equalTo: phoneInputContainer.centerYAnchor),
            countrySeparatorView.widthAnchor.constraint(equalToConstant: 1),
            countrySeparatorView.heightAnchor.constraint(equalToConstant: 26),
            
            // Phone Text Field
            phoneTextField.leadingAnchor.constraint(equalTo: countrySeparatorView.trailingAnchor, constant: 12),
            phoneTextField.trailingAnchor.constraint(equalTo: phoneInputContainer.trailingAnchor, constant: -12),
            phoneTextField.topAnchor.constraint(equalTo: phoneInputContainer.topAnchor),
            phoneTextField.bottomAnchor.constraint(equalTo: phoneInputContainer.bottomAnchor),
            
            // Error Label
            errorLabel.topAnchor.constraint(equalTo: phoneInputContainer.bottomAnchor, constant: 8),
            errorLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            errorLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            
            // Send Code Button
            sendCodeButton.topAnchor.constraint(equalTo: errorLabel.bottomAnchor, constant: 24),
            sendCodeButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            sendCodeButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            sendCodeButton.heightAnchor.constraint(equalToConstant: AppConstants.UI.primaryButtonHeight),
            
            // Terms Footer
            termsNoticeLabel.topAnchor.constraint(equalTo: sendCodeButton.bottomAnchor, constant: 20),
            termsNoticeLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            termsNoticeLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            termsNoticeLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -32)
        ])
    }
    
    // MARK: - User Actions
    
    private func setupActions() {
        phoneTextField.addTarget(self, action: #selector(phoneTextChanged(_:)), for: .editingChanged)
        phoneTextField.addTarget(self, action: #selector(textFieldDidBegin), for: .editingDidBegin)
        phoneTextField.addTarget(self, action: #selector(textFieldDidEnd), for: .editingDidEnd)
        
        countryCodeButton.addTarget(self, action: #selector(countryButtonTapped), for: .touchUpInside)
        sendCodeButton.addTarget(self, action: #selector(sendButtonTapped), for: .touchUpInside)
    }
    
    @objc private func phoneTextChanged(_ tf: UITextField) {
        clearError()
        viewModel.updatePhoneNumber(tf.text ?? "")
    }
    
    @objc private func textFieldDidBegin() {
        clearError()
        phoneInputContainer.setBorder(width: 2.0, color: AppColors.borderFocused)
    }
    
    @objc private func textFieldDidEnd() {
        phoneInputContainer.setBorder(width: 1.5, color: AppColors.border)
    }
    
    @objc private func countryButtonTapped() {
        showCountrySelectionSheet()
    }
    
    @objc private func sendButtonTapped() {
        view.endEditing(true)
        viewModel.sendOTP()
    }
    
    // MARK: - MVVM Bindings
    
    private func setupBindings() {
        // Validation state binding
        viewModel.onValidationStateChanged = { [weak self] isValid in
            guard let self = self else { return }
            self.sendCodeButton.isEnabled = isValid
            UIView.animate(withDuration: 0.25) {
                if isValid {
                    self.sendCodeButton.backgroundColor = AppColors.buttonPrimary
                    self.sendCodeButton.setTitleColor(AppColors.textOnPrimary, for: .normal)
                } else {
                    self.sendCodeButton.backgroundColor = AppColors.buttonDisabled
                    self.sendCodeButton.setTitleColor(AppColors.buttonDisabledTitle, for: .normal)
                }
            }
        }
        
        // Loading state binding
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                self.showLoading(message: "Sending OTP...")
                self.sendCodeButton.isEnabled = false
            } else {
                self.hideLoading()
                self.sendCodeButton.isEnabled = self.viewModel.isValidPhoneNumber
            }
        }
        
        // Error handling binding
        viewModel.onErrorOccurred = { [weak self] message in
            guard let self = self else { return }
            self.showError(message)
        }
    }
    
    // MARK: - Helpers
    
    private func updateCountryButtonUI() {
        let country = viewModel.selectedCountry
        countryCodeButton.setTitle("\(country.flag)  \(country.dialCode) ▾", for: .normal)
    }
    
    private func showCountrySelectionSheet() {
        let alert = UIAlertController(title: "Select Country", message: nil, preferredStyle: .actionSheet)
        
        for country in viewModel.availableCountries {
            let action = UIAlertAction(
                title: "\(country.flag)  \(country.name) (\(country.dialCode))",
                style: .default
            ) { [weak self] _ in
                guard let self = self else { return }
                self.viewModel.selectCountry(country)
                self.updateCountryButtonUI()
            }
            alert.addAction(action)
        }
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        if let popover = alert.popoverPresentationController {
            popover.sourceView = countryCodeButton
            popover.sourceRect = countryCodeButton.bounds
        }
        
        present(alert, animated: true)
    }
    
    private func showError(_ message: String) {
        errorLabel.text = message
        phoneInputContainer.setBorder(width: 1.5, color: AppColors.borderError)
        phoneInputContainer.shake()
        UIView.animate(withDuration: 0.25) {
            self.errorLabel.alpha = 1.0
        }
    }
    
    private func clearError() {
        guard errorLabel.alpha > 0 else { return }
        UIView.animate(withDuration: 0.2) {
            self.errorLabel.alpha = 0
            self.phoneInputContainer.setBorder(width: 2.0, color: AppColors.borderFocused)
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
