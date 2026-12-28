//
//  ProfessionalDetailController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import UIKit

class ProfessionalDetailController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var viewNavigation: CommonNavigationBar!
    @IBOutlet weak var viewMain: UIView!

    @IBOutlet weak var txtFieldClientName: UITextField!
    @IBOutlet weak var txtFieldUnitName: UITextField!
    @IBOutlet weak var txtFieldBranchName: UITextField!
    @IBOutlet weak var txtFieldZoneName: UITextField!
    @IBOutlet weak var txtFieldEmpType: UITextField!
    @IBOutlet weak var txtFieldDepartment: UITextField!
    @IBOutlet weak var txtFieldDesignation: UITextField!
    @IBOutlet weak var txtFieldBand: UITextField!
    @IBOutlet weak var txtFieldGradeLevel: UITextField!
    @IBOutlet weak var txtFieldJobType: UITextField!
    @IBOutlet weak var txtFieldPFMembershipDate: UITextField!
    @IBOutlet weak var txtFieldESIMembershipDate: UITextField!
    @IBOutlet weak var txtFieldESIZone: UITextField!
    @IBOutlet weak var txtFieldPFNumber: UITextField!
    @IBOutlet weak var txtFieldESINumber: UITextField!

    // MARK: - Properties

    var viewModel: ProfessionalDetailViewModelProtocol = ProfessionalDetailViewModel()

    private var allTextFields: [UITextField?] {
        [
            txtFieldClientName,
            txtFieldUnitName,
            txtFieldBranchName,
            txtFieldZoneName,
            txtFieldEmpType,
            txtFieldDepartment,
            txtFieldDesignation,
            txtFieldBand,
            txtFieldGradeLevel,
            txtFieldJobType,
            txtFieldPFMembershipDate,
            txtFieldESIMembershipDate,
            txtFieldESIZone,
            txtFieldPFNumber,
            txtFieldESINumber
        ]
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        bindViewModel()
        renderProfessionalDetails()
        viewModel.loadProfessionalDetails()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        viewMain?.superview?.backgroundColor = .clear
        viewMain?.backgroundColor = .white
        viewMain?.setCornerRadius(16)
        viewMain?.addShadow()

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
        let placeholder = ProfessionalDetailViewModel.Constants.emptyPlaceholder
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
                if self.viewModel.professionalDetail == nil {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.renderProfessionalDetails()
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
    }

    private func renderProfessionalDetails() {
        guard let detail = viewModel.professionalDetail else { return }
        txtFieldClientName?.text = detail.clientName
        txtFieldUnitName?.text = detail.unitName
        txtFieldBranchName?.text = detail.branchName
        txtFieldZoneName?.text = detail.zonalOffice
        txtFieldEmpType?.text = detail.employeeType
        txtFieldDepartment?.text = detail.department
        txtFieldDesignation?.text = detail.designation
        txtFieldBand?.text = detail.band
        txtFieldGradeLevel?.text = detail.gradeLevel
        txtFieldJobType?.text = detail.jobType
        txtFieldPFMembershipDate?.text = detail.pfMembershipDate
        txtFieldESIMembershipDate?.text = detail.esiMembershipDate
        txtFieldESIZone?.text = detail.esiZone
        txtFieldPFNumber?.text = detail.pfNumber
        txtFieldESINumber?.text = detail.esiNumber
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

extension ProfessionalDetailController: UITextFieldDelegate {

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return false
    }
}
