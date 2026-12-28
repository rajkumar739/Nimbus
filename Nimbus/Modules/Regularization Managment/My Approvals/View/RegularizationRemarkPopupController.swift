//
//  RegularizationRemarkPopupController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 21/12/26.
//

import UIKit

/// Common modal popup prompting the approver to enter remarks before approving or rejecting a regularization request.
final class RegularizationRemarkPopupController: UIViewController {

    // MARK: - Properties

    private let action: RegularizationApprovalAction
    private let requesterTitle: String
    private let onConfirm: (String) -> Void

    private var cardCenterYConstraint: NSLayoutConstraint?

    // MARK: - UI Elements

    private let cardView: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.background
        view.setCornerRadius(16)
        view.setBorder(width: 1, color: AppColors.border)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.title3
        label.textColor = AppColors.textPrimary
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.footnote
        label.textColor = AppColors.textSecondary
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let fieldCaptionLabel: UILabel = {
        let label = UILabel()
        label.text = "Remarks"
        label.font = AppFonts.captionSemiBold
        label.textColor = AppColors.textPrimary
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let remarkFieldContainer: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.surfaceSecondary
        view.setCornerRadius(10)
        view.setBorder(width: 1, color: AppColors.border)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let remarkTextField: UITextField = {
        let textField = UITextField()
        textField.font = AppFonts.subheadline
        textField.textColor = AppColors.textPrimary
        textField.placeholder = "Enter remarks..."
        textField.borderStyle = .none
        textField.clearButtonMode = .whileEditing
        textField.returnKeyType = .done
        textField.autocapitalizationType = .sentences
        textField.translatesAutoresizingMaskIntoConstraints = false
        return textField
    }()

    private let validationErrorLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.caption
        label.textColor = AppColors.error
        label.numberOfLines = 0
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let cancelButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Cancel", for: .normal)
        button.titleLabel?.font = AppFonts.buttonSmall
        button.backgroundColor = AppColors.surfaceSecondary
        button.setTitleColor(AppColors.textPrimary, for: .normal)
        button.setCornerRadius(10)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let confirmButton: UIButton = {
        let button = UIButton(type: .system)
        button.titleLabel?.font = AppFonts.buttonSmall
        button.setCornerRadius(10)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    // MARK: - Initialization

    init(
        action: RegularizationApprovalAction,
        requesterTitle: String,
        onConfirm: @escaping (String) -> Void
    ) {
        self.action = action
        self.requesterTitle = requesterTitle
        self.onConfirm = onConfirm
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        configureContent()
        setupActions()
        registerKeyboardNotifications()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        remarkTextField.becomeFirstResponder()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = UIColor.black.withAlphaComponent(0.45)

        view.addSubview(cardView)
        cardView.addShadow(opacity: 0.16, offset: CGSize(width: 0, height: 8), radius: 16)

        remarkFieldContainer.addSubview(remarkTextField)

        let buttonStack = UIStackView(arrangedSubviews: [cancelButton, confirmButton])
        buttonStack.axis = .horizontal
        buttonStack.distribution = .fillEqually
        buttonStack.spacing = 12
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        let contentStack = UIStackView(arrangedSubviews: [
            titleLabel,
            subtitleLabel,
            fieldCaptionLabel,
            remarkFieldContainer,
            validationErrorLabel,
            buttonStack
        ])
        contentStack.axis = .vertical
        contentStack.spacing = 8
        contentStack.setCustomSpacing(4, after: titleLabel)
        contentStack.setCustomSpacing(14, after: subtitleLabel)
        contentStack.setCustomSpacing(6, after: fieldCaptionLabel)
        contentStack.setCustomSpacing(14, after: validationErrorLabel)
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        cardView.addSubview(contentStack)

        let centerY = cardView.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        cardCenterYConstraint = centerY

        NSLayoutConstraint.activate([
            cardView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            cardView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            centerY,

            contentStack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -20),

            remarkFieldContainer.heightAnchor.constraint(equalToConstant: 46),
            remarkTextField.topAnchor.constraint(equalTo: remarkFieldContainer.topAnchor, constant: 6),
            remarkTextField.bottomAnchor.constraint(equalTo: remarkFieldContainer.bottomAnchor, constant: -6),
            remarkTextField.leadingAnchor.constraint(equalTo: remarkFieldContainer.leadingAnchor, constant: 12),
            remarkTextField.trailingAnchor.constraint(equalTo: remarkFieldContainer.trailingAnchor, constant: -12),

            cancelButton.heightAnchor.constraint(equalToConstant: 42),
            confirmButton.heightAnchor.constraint(equalToConstant: 42)
        ])
    }

    private func configureContent() {
        titleLabel.text = action.popupTitle
        subtitleLabel.text = requesterTitle
        subtitleLabel.isHidden = requesterTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        confirmButton.setTitle(action.confirmButtonTitle, for: .normal)
        switch action {
        case .approve:
            confirmButton.backgroundColor = AppColors.approveBackground
            confirmButton.setTitleColor(AppColors.approvedGreen, for: .normal)
        case .reject:
            confirmButton.backgroundColor = AppColors.highBackground
            confirmButton.setTitleColor(AppColors.highText, for: .normal)
        }
    }

    private func setupActions() {
        remarkTextField.delegate = self
        remarkTextField.addTarget(self, action: #selector(handleRemarkChanged), for: .editingChanged)
        cancelButton.addTarget(self, action: #selector(handleCancelTap), for: .touchUpInside)
        confirmButton.addTarget(self, action: #selector(handleConfirmTap), for: .touchUpInside)

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleBackgroundTap(_:)))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }

    private func registerKeyboardNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleKeyboardWillChange(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleKeyboardWillChange(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    // MARK: - Actions

    @objc private func handleRemarkChanged() {
        if !validationErrorLabel.isHidden {
            validationErrorLabel.isHidden = true
            validationErrorLabel.text = nil
            remarkFieldContainer.setBorder(width: 1, color: AppColors.border)
        }
    }

    @objc private func handleCancelTap() {
        view.endEditing(true)
        dismiss(animated: true)
    }

    @objc private func handleConfirmTap() {
        let remarks = remarkTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !remarks.isEmpty else {
            validationErrorLabel.text = "Please enter remarks."
            validationErrorLabel.isHidden = false
            remarkFieldContainer.setBorder(width: 1, color: AppColors.borderError)
            remarkFieldContainer.shake()
            return
        }

        view.endEditing(true)
        dismiss(animated: true) { [onConfirm] in
            onConfirm(remarks)
        }
    }

    @objc private func handleBackgroundTap(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: view)
        if !cardView.frame.contains(location) {
            view.endEditing(true)
        }
    }

    @objc private func handleKeyboardWillChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let endFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            return
        }

        let duration = (userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval) ?? 0.25
        let isHiding = notification.name == UIResponder.keyboardWillHideNotification
        let keyboardFrame = view.convert(endFrame, from: nil)

        let offset: CGFloat
        if isHiding {
            offset = 0
        } else {
            let cardBottomWithDefaultCenter = (view.bounds.height + cardView.bounds.height) / 2
            let overlap = cardBottomWithDefaultCenter + 16 - keyboardFrame.minY
            offset = overlap > 0 ? -overlap : 0
        }

        cardCenterYConstraint?.constant = offset
        UIView.animate(withDuration: duration) {
            self.view.layoutIfNeeded()
        }
    }
}

// MARK: - UITextFieldDelegate

extension RegularizationRemarkPopupController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        handleConfirmTap()
        return true
    }
}
