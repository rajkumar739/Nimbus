//
//  CommunicationDetailController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import UIKit

class CommunicationDetailController: UIViewController {

    // MARK: - Navigation

    @IBOutlet weak var viewNavigation: CommonNavigationBar!

    // MARK: - Present Address

    @IBOutlet weak var presentVillageNameTextField: UITextField!
    @IBOutlet weak var presentStreetNameTextField: UITextField!
    @IBOutlet weak var presentPoliceStationTextField: UITextField!
    @IBOutlet weak var presentTehsilTextField: UITextField!
    @IBOutlet weak var presentDistrictTextField: UITextField!
    @IBOutlet weak var presentStateTextField: UITextField!
    @IBOutlet weak var presentPinCodeTextField: UITextField!
    @IBOutlet weak var presentNRSTextField: UITextField!
    @IBOutlet weak var presentTQTextField: UITextField!
    @IBOutlet weak var presentView: UIView!

    // MARK: - Permanent Address

    @IBOutlet weak var permanentVillageNameTextField: UITextField!
    @IBOutlet weak var permanentStreetNameTextField: UITextField!
    @IBOutlet weak var permanentPoliceStationTextField: UITextField!
    @IBOutlet weak var permanentTehsilTextField: UITextField!
    @IBOutlet weak var permanentDistrictTextField: UITextField!
    @IBOutlet weak var permanentStateTextField: UITextField!
    @IBOutlet weak var permanentPinCodeTextField: UITextField!
    @IBOutlet weak var permanentNRSTextField: UITextField!
    @IBOutlet weak var permanentTQTextField: UITextField!
    @IBOutlet weak var premsnetView: UIView!

    // MARK: - Properties

    var viewModel: CommunicationDetailViewModelProtocol = CommunicationDetailViewModel()

    private var allTextFields: [UITextField?] {
        [
            presentVillageNameTextField,
            presentStreetNameTextField,
            presentPoliceStationTextField,
            presentTehsilTextField,
            presentDistrictTextField,
            presentStateTextField,
            presentPinCodeTextField,
            presentNRSTextField,
            presentTQTextField,
            permanentVillageNameTextField,
            permanentStreetNameTextField,
            permanentPoliceStationTextField,
            permanentTehsilTextField,
            permanentDistrictTextField,
            permanentStateTextField,
            permanentPinCodeTextField,
            permanentNRSTextField,
            permanentTQTextField
        ]
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        bindViewModel()
        renderCommunicationDetails()
        viewModel.loadCommunicationDetails()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        presentView?.superview?.backgroundColor = .clear

        [presentView, premsnetView].forEach { cardView in
            cardView?.backgroundColor = .white
            cardView?.setCornerRadius(16)
            cardView?.addShadow()
        }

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
        let placeholder = CommunicationDetailViewModel.Constants.emptyPlaceholder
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
                if self.viewModel.communicationDetail == nil {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.renderCommunicationDetails()
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
    }

    private func renderCommunicationDetails() {
        guard let detail = viewModel.communicationDetail else { return }

        // Present Address
        presentVillageNameTextField?.text = detail.presentVillage
        presentStreetNameTextField?.text = detail.presentStreet
        presentPoliceStationTextField?.text = detail.presentPoliceStation
        presentTehsilTextField?.text = detail.presentTehsil
        presentDistrictTextField?.text = detail.presentDistrict
        presentStateTextField?.text = detail.presentState
        presentPinCodeTextField?.text = detail.presentPinCode
        presentNRSTextField?.text = detail.presentNRS
        presentTQTextField?.text = detail.presentTQ

        // Permanent Address
        permanentVillageNameTextField?.text = detail.permanentVillage
        permanentStreetNameTextField?.text = detail.permanentStreet
        permanentPoliceStationTextField?.text = detail.permanentPoliceStation
        permanentTehsilTextField?.text = detail.permanentTehsil
        permanentDistrictTextField?.text = detail.permanentDistrict
        permanentStateTextField?.text = detail.permanentState
        permanentPinCodeTextField?.text = detail.permanentPinCode
        permanentNRSTextField?.text = detail.permanentNRS
        permanentTQTextField?.text = detail.permanentTQ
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

extension CommunicationDetailController: UITextFieldDelegate {

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return false
    }
}
