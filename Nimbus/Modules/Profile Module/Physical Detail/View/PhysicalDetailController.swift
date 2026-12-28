//
//  PhysicalDetailController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import UIKit

class PhysicalDetailController: UIViewController {

    // MARK: - Navigation

    @IBOutlet weak var viewNavigation: CommonNavigationBar!

    // MARK: - Outlets

    @IBOutlet weak var txtFieldHeight: UITextField!
    @IBOutlet weak var txtFieldWeight: UITextField!
    @IBOutlet weak var txtFieldBloodGroup: UITextField!
    @IBOutlet weak var txtFieldMedialHistory: UITextField!
    @IBOutlet weak var viewPhyscial: UIView!

    // MARK: - Properties

    var viewModel: PhysicalDetailViewModelProtocol = PhysicalDetailViewModel()

    private var allTextFields: [UITextField?] {
        [
            txtFieldHeight,
            txtFieldWeight,
            txtFieldBloodGroup,
            txtFieldMedialHistory
        ]
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        bindViewModel()
        renderPhysicalDetails()
        viewModel.loadPhysicalDetails()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        viewPhyscial?.superview?.backgroundColor = .clear

        viewPhyscial?.backgroundColor = .white
        viewPhyscial?.setCornerRadius(16)
        viewPhyscial?.addShadow()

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
        let placeholder = PhysicalDetailViewModel.Constants.emptyPlaceholder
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
                if self.viewModel.physicalDetail == nil {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.renderPhysicalDetails()
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
    }

    private func renderPhysicalDetails() {
        guard let detail = viewModel.physicalDetail else { return }

        txtFieldHeight?.text = detail.height
        txtFieldWeight?.text = detail.weight
        txtFieldBloodGroup?.text = detail.bloodGroup
        txtFieldMedialHistory?.text = detail.medicalHistory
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

extension PhysicalDetailController: UITextFieldDelegate {

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return false
    }
}
