//
//  BankDetailController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import UIKit

class BankDetailController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var viewNavigation: CommonNavigationBar!
    @IBOutlet weak var viewBank: UIView!
    @IBOutlet weak var txtFieldBankName: UITextField!
    @IBOutlet weak var txtFieldPayMode: UITextField!
    @IBOutlet weak var txtFieldIFSC: UITextField!
    @IBOutlet weak var txtFieldAccountNum: UITextField!

    // MARK: - Properties

    var viewModel: BankDetailViewModelProtocol = BankDetailViewModel()

    private var allTextFields: [UITextField?] {
        [
            txtFieldPayMode,
            txtFieldBankName,
            txtFieldAccountNum,
            txtFieldIFSC
        ]
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        bindViewModel()
        renderBankDetails()
        viewModel.loadBankDetails()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        viewBank?.superview?.backgroundColor = .clear
        viewBank?.backgroundColor = .white
        viewBank?.setCornerRadius(16)
        viewBank?.addShadow()

        allTextFields.forEach { textField in
            guard let textField = textField else { return }
            configureReadOnlyTextField(textField)
        }
        resetTextFields()
    }

    private func configureReadOnlyTextField(_ textField: UITextField) {
        textField.delegate = self
        textField.isUserInteractionEnabled = false
        textField.tintColor = .clear
        textField.inputView = UIView()
        textField.borderStyle = .none
        textField.backgroundColor = AppColors.surface
        textField.textColor = AppColors.textPrimary
        textField.font = AppFonts.subheadlineMedium
        textField.setCornerRadius(12)
        textField.setBorder(width: 1, color: AppColors.border)
        textField.setLeftPaddingPoints(12)
        textField.setRightPaddingPoints(12)
    }

    private func resetTextFields() {
        let placeholder = BankDetailViewModel.Constants.emptyPlaceholder
        allTextFields.forEach { $0?.text = placeholder }
    }

    private func setupNavigationBar() {
        if let viewNavigation = viewNavigation {
            viewNavigation.configure(
                title: viewModel.screenTitle,
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                }
            )
        } else {
            CommonNavigationBar.attach(
                to: self,
                title: viewModel.screenTitle,
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                }
            )
        }
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                if self.viewModel.bankDetail == nil {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.renderBankDetails()
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
    }

    private func renderBankDetails() {
        guard let detail = viewModel.bankDetail else { return }
        txtFieldPayMode?.text = detail.payMode
        txtFieldBankName?.text = detail.bankName
        txtFieldAccountNum?.text = detail.accountNumber
        txtFieldIFSC?.text = detail.ifscCode
    }

    // MARK: - Navigation

    private func handleBackAction() {
        if let nav = navigationController, nav.viewControllers.first != self {
            nav.popViewController(animated: true)
        } else if presentingViewController != nil {
            dismiss(animated: true)
        }
    }
}

// MARK: - UITextFieldDelegate

extension BankDetailController: UITextFieldDelegate {

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return false
    }
}
