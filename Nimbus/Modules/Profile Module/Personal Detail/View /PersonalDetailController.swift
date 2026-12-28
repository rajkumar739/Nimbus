//
//  PersonalDetailController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 22/12/26.
//

import UIKit

class PersonalDetailController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var viewNavigation: CommonNavigationBar!
    @IBOutlet weak var viewMain: UIView!

    @IBOutlet weak var txtFieldFatherNam: UITextField!
    @IBOutlet weak var txtFieldMotherNam: UITextField!
    @IBOutlet weak var txtFieldSpouseNam: UITextField!
    @IBOutlet weak var txtFieldEmail: UITextField!
    @IBOutlet weak var txtFieldEmployeStatu: UITextField!
    @IBOutlet weak var txtFieldDOB: UITextField!
    @IBOutlet weak var txtFieldDOM: UITextField!
    @IBOutlet weak var txtFieldAadharNo: UITextField!
    @IBOutlet weak var txtFieldMobile: UITextField!
    @IBOutlet weak var txtFieldPANNo: UITextField!
    @IBOutlet weak var txtFieldUANNo: UITextField!
    @IBOutlet weak var txtFieldMartiStatus: UITextField!

    // MARK: - Properties

    var viewModel: PersonalDetailViewModelProtocol = PersonalDetailViewModel()

    private var allTextFields: [UITextField?] {
        [
            txtFieldFatherNam,
            txtFieldMotherNam,
            txtFieldSpouseNam,
            txtFieldEmail,
            txtFieldEmployeStatu,
            txtFieldDOB,
            txtFieldDOM,
            txtFieldAadharNo,
            txtFieldMobile,
            txtFieldPANNo,
            txtFieldUANNo,
            txtFieldMartiStatus
        ]
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        bindViewModel()
        renderPersonalDetails()
        viewModel.loadPersonalDetails()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        viewMain?.backgroundColor = .white
        viewMain?.setCornerRadius(16)
        viewMain?.addShadow()
        viewMain?.setBorder(width: 1, color: AppColors.border)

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
        let placeholder = PersonalDetailViewModel.Constants.emptyPlaceholder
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
                if self.viewModel.personalDetail == nil {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.renderPersonalDetails()
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
    }

    private func renderPersonalDetails() {
        guard let detail = viewModel.personalDetail else { return }
        txtFieldFatherNam?.text = detail.fatherName
        txtFieldMotherNam?.text = detail.motherName
        txtFieldSpouseNam?.text = detail.spouseName
        txtFieldEmail?.text = detail.email
        txtFieldEmployeStatu?.text = detail.employeeStatus
        txtFieldDOB?.text = detail.dob
        txtFieldDOM?.text = detail.dom
        txtFieldAadharNo?.text = detail.aadhaarNumber
        txtFieldMobile?.text = detail.mobile
        txtFieldPANNo?.text = detail.panNumber
        txtFieldUANNo?.text = detail.uanNumber
        txtFieldMartiStatus?.text = detail.maritalStatus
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

extension PersonalDetailController: UITextFieldDelegate {

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return false
    }
}
