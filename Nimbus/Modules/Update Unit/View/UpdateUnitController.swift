//
//  UpdateUnitController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import UIKit

class UpdateUnitController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var unitUpdateCodeTextField: UITextField!
    @IBOutlet weak var unitCodeLabel: UILabel!
    @IBOutlet weak var scanButton: UIButton!
    @IBOutlet weak var unitNameLabel: UILabel!
    @IBOutlet weak var unitLocationLabel: UILabel!
    @IBOutlet weak var currenAddressLabel: UILabel!
    @IBOutlet weak var currentCorridorLabel: UILabel!
    @IBOutlet weak var unitStackView: UIStackView!
    @IBOutlet weak var curretLoctionCodeView: UIStackView!
    @IBOutlet weak var verifyButton: UIButton!
    @IBOutlet weak var updateUnitBtn: UIButton!
    @IBOutlet weak var viewNavigation: CommonNavigationBar!

    // MARK: - Dependencies

    private var viewModel: UpdateUnitViewModelProtocol = UpdateUnitViewModel()
    private var locationService: LocationServiceProtocol = LocationManager.shared
    private var currentLocationInfo: CurrentLocationInfo?
    private var isFetchingLocationForUpdate = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        setupActions()
        bindViewModel()
        setUnitDetailsVisible(false)
        hideKeyboardWhenTappedAround()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        locationService.requestWhenInUseAuthorizationIfNeeded()
    }

    // MARK: - Configuration

    func configure(
        viewModel: UpdateUnitViewModelProtocol,
        locationService: LocationServiceProtocol = LocationManager.shared) {
        self.viewModel = viewModel
        self.locationService = locationService
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background

        unitUpdateCodeTextField?.borderStyle = .none
        unitUpdateCodeTextField?.applyNimbusInputStyle(placeholder: "Enter Unit Code", leftPadding: 14)
        unitUpdateCodeTextField?.returnKeyType = .search
        unitUpdateCodeTextField?.autocorrectionType = .no
        unitUpdateCodeTextField?.delegate = self

        verifyButton?.backgroundColor = AppColors.buttonPrimary
        verifyButton?.setTitleColor(AppColors.textOnPrimary, for: .normal)
        verifyButton?.titleLabel?.font = AppFonts.button
        verifyButton?.setCornerRadius(AppConstants.UI.cornerRadiusMedium)

        updateUnitBtn?.titleLabel?.font = AppFonts.button
        updateUnitBtn?.setCornerRadius(AppConstants.UI.cornerRadiusMedium)

        [unitCodeLabel, unitNameLabel, unitLocationLabel, currenAddressLabel, currentCorridorLabel].forEach {
            $0?.font = AppFonts.subheadline
            $0?.textColor = AppColors.textPrimary
        }
    }

    private func setupNavigationBar() {
        if let viewNavigation = viewNavigation {
            viewNavigation.configure(
                title: "Update unit",
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                })
        } else {
            CommonNavigationBar.attach(
                to: self,
                title: "Update unit",
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                })
        }
    }

    private func setupActions() {
        verifyButton?.addTarget(self, action: #selector(verifyButtonTapped), for: .touchUpInside)
        updateUnitBtn?.addTarget(self, action: #selector(updateUnitButtonTapped), for: .touchUpInside)
        unitUpdateCodeTextField?.addTarget(self, action: #selector(unitCodeEditingChanged), for: .editingChanged)
    }

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.verifyButton?.isEnabled = !isLoading
            self.refreshUpdateButtonState()
            if isLoading {
                self.showLoadingHUD(message: self.viewModel.loadingMessage)
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onUnitFound = { [weak self] unit in
            self?.renderUnitDetails(unit)
        }

        viewModel.onUnitCleared = { [weak self] in
            self?.setUnitDetailsVisible(false)
        }

        viewModel.onUnitLocationUpdated = { [weak self] message in
            self?.showAlert(
                title: AppConstants.Strings.unitLocationUpdateSuccessTitle,
                message: message
            )
        }

        viewModel.onErrorOccurred = { [weak self] title, message, requiresReauthentication in
            guard let self = self else { return }
            if self.viewModel.matchedUnit == nil {
                self.setUnitDetailsVisible(false)
            }
            self.showAlert(title: title, message: message) { [weak self] in
                if requiresReauthentication {
                    self?.navigateToLogin()
                }
            }
        }
    }

    private func renderUnitDetails(_ unit: UnitDetails) {
        unitCodeLabel?.text = "Unit Code: \(unit.trimmedUnitCode)"
        unitNameLabel?.text = "Unit Name: \(unit.trimmedUnitName)"
        unitLocationLabel?.attributedText = makeLocationStatusText(hasCoordinates: unit.hasLocationCoordinates)

        if let currentLocationInfo = currentLocationInfo {
            renderCurrentLocation(currentLocationInfo)
        } else {
            currenAddressLabel?.isHidden = true
            if let coordinates = unit.formattedCoordinates {
                currentCorridorLabel?.text = "Current Coordinate: \(coordinates)"
                currentCorridorLabel?.textColor = AppColors.textPrimary
            } else {
                currentCorridorLabel?.text = "Current Coordinate: Fetching current location..."
                currentCorridorLabel?.textColor = AppColors.textSecondary
            }
            fetchCurrentLocation(showPermissionAlertOnDenied: false)
        }

        setUnitDetailsVisible(true)
        refreshUpdateButtonState(for: unit)
    }

    private func renderCurrentLocation(_ info: CurrentLocationInfo) {
        if let address = info.address, !address.isEmpty {
            currenAddressLabel?.text = "Current Address: \(address)"
            currenAddressLabel?.isHidden = false
        } else {
            currenAddressLabel?.isHidden = true
        }
        currentCorridorLabel?.text = "Current Coordinate: \(info.formattedCoordinates)"
        currentCorridorLabel?.textColor = AppColors.textPrimary
    }

    private func fetchCurrentLocation(showPermissionAlertOnDenied: Bool, onSuccess: ((CurrentLocationInfo) -> Void)? = nil) {
        locationService.requestCurrentLocation { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let info):
                self.currentLocationInfo = info
                self.renderCurrentLocation(info)
                if onSuccess != nil {
                    self.isFetchingLocationForUpdate = false
                }
                self.refreshUpdateButtonState()
                onSuccess?(info)

            case .failure(let error):
                if onSuccess != nil {
                    self.isFetchingLocationForUpdate = false
                }
                self.refreshUpdateButtonState()
                if self.viewModel.matchedUnit?.hasLocationCoordinates != true {
                    self.currentCorridorLabel?.text = "Current Coordinate: Not available"
                    self.currentCorridorLabel?.textColor = AppColors.textSecondary
                }
                if showPermissionAlertOnDenied {
                    self.handleLocationError(error)
                }
            }
        }
    }

    private func handleLocationError(_ error: LocationError) {
        switch error {
        case .permissionDenied, .servicesDisabled:
            let title = error == .servicesDisabled
                ? AppConstants.Strings.locationServicesDisabledTitle
                : AppConstants.Strings.locationPermissionTitle
            showLocationSettingsAlert(title: title, message: error.localizedDescription)

        case .unableToFetchLocation(let message):
            showAlert(title: "Location Unavailable", message: message)
        }
    }

    private func showLocationSettingsAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            guard let settingsURL = URL(string: UIApplication.openSettingsURLString),
                  UIApplication.shared.canOpenURL(settingsURL) else {
                return
            }
            UIApplication.shared.open(settingsURL)
        })
        present(alert, animated: true)
    }

    private func makeLocationStatusText(hasCoordinates: Bool) -> NSAttributedString {
        let prefix = AppConstants.Strings.unitLocationUpdatedPrefix
        let status = hasCoordinates
            ? AppConstants.Strings.unitLocationUpdatedYes
            : AppConstants.Strings.unitLocationUpdatedNo
        let statusColor = hasCoordinates ? AppColors.approvedGreen : AppColors.highText

        let attributed = NSMutableAttributedString(string: prefix,attributes: [.font: AppFonts.subheadline,.foregroundColor: AppColors.textPrimary])
        attributed.append(
            NSAttributedString(string: status,attributes: [.font: AppFonts.subheadlineBold,.foregroundColor: statusColor]))
        return attributed
    }

    private func setUnitDetailsVisible(_ isVisible: Bool) {
        let shouldHide = !isVisible
        unitStackView?.isHidden = shouldHide
        curretLoctionCodeView?.isHidden = shouldHide
        updateUnitBtn?.isHidden = shouldHide
        scanButton?.isHidden = shouldHide
    }

    private func refreshUpdateButtonState(for unit: UnitDetails? = nil) {
        let targetUnit = unit ?? viewModel.matchedUnit
        let isAlreadyUpdated = targetUnit?.hasLocationCoordinates == true
        let shouldEnable = !isAlreadyUpdated && !viewModel.isLoading && !isFetchingLocationForUpdate
        updateUnitBtn?.isEnabled = shouldEnable
        updateUnitBtn?.alpha = shouldEnable ? 1.0 : 0.5
    }

    // MARK: - Actions

    private func handleBackAction() {
        if let nav = navigationController, nav.viewControllers.first != self {
            nav.popViewController(animated: true)
        } else if presentingViewController != nil {
            dismiss(animated: true)
        }
    }

    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else {return}
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }

    @objc private func unitCodeEditingChanged() {
        let code = unitUpdateCodeTextField?.text ?? ""
        viewModel.updateEnteredUnitCode(code)
    }

    @objc private func verifyButtonTapped() {
        view.endEditing(true)
        let code = unitUpdateCodeTextField?.text ?? ""
        viewModel.verifyUnit(code: code)
    }

    @objc private func updateUnitButtonTapped() {
        view.endEditing(true)
        guard !viewModel.isLoading,
              !isFetchingLocationForUpdate,
              viewModel.matchedUnit?.hasLocationCoordinates != true else {
            return
        }
        isFetchingLocationForUpdate = true
        refreshUpdateButtonState()
        fetchCurrentLocation(showPermissionAlertOnDenied: true) { [weak self] locationInfo in
            self?.viewModel.updateUnitLocation(with: locationInfo)
        }
    }
}

extension UpdateUnitController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        verifyButtonTapped()
        return true
    }
}
