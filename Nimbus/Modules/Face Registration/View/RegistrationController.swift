//
//  RegistrationController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import AVFoundation
import UIKit

class RegistrationController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var faceContainerView: UIView!
    @IBOutlet weak var circlePreviewView: UIView!
    @IBOutlet weak var faceStatusBadgeView: UIView!
    @IBOutlet weak var faceStatusLabel: UILabel!
    @IBOutlet weak var employeeInfoCardView: UIView!
    @IBOutlet weak var captureFaceButton: UIButton!
    @IBOutlet weak var backButton: UIButton!
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var stackViewButton: UIButton! 

    // MARK: - Properties

    var isFaceVerificationMode: Bool = false {
        didSet {
            if isViewLoaded {
                applyPresentationModeUI()
            }
        }
    }

    var onFaceVerificationSuccess: ((String) -> Void)?

    private var viewModel: RegistrationViewModelProtocol = RegistrationViewModel()
    private let faceManager: FaceManager = .shared
    private var isCameraSessionActive = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        bindViewModel()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        checkCameraPermissionAndStartSession()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopFaceSession()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyRoundedShapes()
        if let circlePreviewView = circlePreviewView, isCameraSessionActive {
            faceManager.updatePreviewBounds(to: circlePreviewView.bounds)
        }
    }

    // MARK: - Configuration

    func configure(viewModel: RegistrationViewModelProtocol) {
        self.viewModel = viewModel
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        faceContainerView?.backgroundColor = AppColors.background
        backButton?.tintColor = AppColors.textPrimary

        circlePreviewView?.backgroundColor = AppColors.cardSurface
        circlePreviewView?.setBorder(width: 2, color: AppColors.royalBlue.withAlphaComponent(0.25))

        faceStatusBadgeView?.backgroundColor = AppColors.cardSurface
        faceStatusBadgeView?.setBorder(width: 1, color: AppColors.border)
        faceStatusLabel?.text = AppConstants.Face.RegisterFace.initialFacePrompt
        faceStatusLabel?.textColor = AppColors.textSecondary
        faceStatusLabel?.font = AppFonts.subheadlineMedium
        faceStatusLabel?.adjustsFontSizeToFitWidth = true
        faceStatusLabel?.minimumScaleFactor = 0.75

//        employeeInfoCardView?.backgroundColor = .clear

        captureFaceButton?.backgroundColor = AppColors.buttonPrimary
        captureFaceButton?.setTitleColor(AppColors.textOnPrimary, for: .normal)
        captureFaceButton?.titleLabel?.font = AppFonts.button
        captureFaceButton?.alpha = 0.75
        employeeInfoCardView.setCornerRadius(12)
        applyPresentationModeUI()
    }

    private func applyPresentationModeUI() {
        if isFaceVerificationMode {
            lblTitle?.text = "Face Verification"
            stackViewButton?.isHidden = true
            employeeInfoCardView?.isHidden = true
        } else {
            lblTitle?.text = "Face Registration"
            stackViewButton?.isHidden = false
            employeeInfoCardView?.isHidden = false
        }
    }

    private func applyRoundedShapes() {
        if let circlePreviewView = circlePreviewView {
            circlePreviewView.setCornerRadius(min(circlePreviewView.bounds.width, circlePreviewView.bounds.height) / 2)
        }
        if let faceStatusBadgeView = faceStatusBadgeView {
            faceStatusBadgeView.setCornerRadius(faceStatusBadgeView.bounds.height / 2)
        }
        if let captureFaceButton = captureFaceButton {
            captureFaceButton.setCornerRadius(captureFaceButton.bounds.height / 2)
        }
    }

    private func bindViewModel() {
        viewModel.onLoadingChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.captureFaceButton?.isEnabled = !isLoading
            if isLoading {
                self.showLoadingHUD(message: self.viewModel.loadingMessage)
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onFaceStatusChanged = { [weak self] message, color, isReady in
            guard let self = self else { return }
            self.faceStatusLabel?.text = message
            self.faceStatusLabel?.textColor = color
            self.faceStatusBadgeView?.setBorder(width: 1, color: color.withAlphaComponent(0.5))
            self.circlePreviewView?.setBorder(width: isReady ? 3 : 2, color: color)
            self.captureFaceButton?.alpha = isReady ? 1.0 : 0.75
        }

        viewModel.onRegistrationSuccess = { [weak self] message in
            guard let self = self else { return }
            self.stopFaceSession()
            self.showAlert(
                title: AppConstants.Face.RegisterFace.registrationCompleteTitle,
                message: message
            ) { [weak self] in
                self?.handleBackAction()
            }
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            guard let self = self else { return }
            self.showAlert(title: title, message: message) { [weak self] in
                guard let self = self else { return }
                if self.isCameraSessionActive,
                   AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                    self.faceManager.retry()
                }
            }
        }

        viewModel.onReadyForLiveFaceVerification = { [weak self] userId in
            self?.startFaceVerificationSession(userId: userId)
        }

        viewModel.onFaceVerificationSuccess = { [weak self] message in
            self?.completeFaceVerification(with: message)
        }

        viewModel.onVerificationError = { [weak self] title, message, canRetry, requiresReauthentication in
            self?.handleVerificationErrorAlert(
                title: title,
                message: message,
                canRetry: canRetry,
                requiresReauthentication: requiresReauthentication
            )
        }
    }

    // MARK: - Camera Permission & Session

    private func checkCameraPermissionAndStartSession() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            beginActiveFaceFlow()

        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if granted {
                        self.beginActiveFaceFlow()
                    } else {
                        self.updateDeniedPermissionState()
                        self.showCameraPermissionAlert()
                    }
                }
            }

        case .denied, .restricted:
            updateDeniedPermissionState()
            showCameraPermissionAlert()

        @unknown default:
            updateDeniedPermissionState()
            showCameraPermissionAlert()
        }
    }

    private func beginActiveFaceFlow() {
        if isFaceVerificationMode {
            viewModel.prepareFaceVerification()
        } else {
            startFaceSession()
        }
    }

    private func startFaceSession() {
        guard let circlePreviewView = circlePreviewView, !isCameraSessionActive else { return }
        isCameraSessionActive = true
        viewModel.resetFaceState()
        faceManager.startRegistration(
            userId: viewModel.employeeCode,
            userName: viewModel.employeeName,
            previewView: circlePreviewView,
            delegate: self
        )
    }

    private func startFaceVerificationSession(userId: String) {
        guard let circlePreviewView = circlePreviewView else { return }
        stopFaceSession()
        isCameraSessionActive = true
        viewModel.resetFaceState()
        faceManager.startVerification(
            userId: userId,
            previewView: circlePreviewView,
            delegate: self
        )
    }

    private func stopFaceSession() {
        guard isCameraSessionActive else { return }
        isCameraSessionActive = false
        faceManager.cancel()
    }

    private func updateDeniedPermissionState() {
        faceStatusLabel?.text = AppConstants.Face.RegisterFace.cameraPermissionTitle
        faceStatusLabel?.textColor = AppColors.feedbackError
        faceStatusBadgeView?.setBorder(width: 1, color: AppColors.feedbackError.withAlphaComponent(0.5))
        circlePreviewView?.setBorder(width: 2, color: AppColors.feedbackError)
        captureFaceButton?.alpha = 0.75
    }

    private func showCameraPermissionAlert() {
        guard presentedViewController == nil else { return }

        let alert = UIAlertController(
            title: AppConstants.Face.RegisterFace.cameraPermissionTitle,
            message: AppConstants.Face.RegisterFace.cameraPermissionMessage,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: AppConstants.Face.Common.cancel, style: .cancel))
        alert.addAction(UIAlertAction(title: AppConstants.Face.Common.openSettings, style: .default) { _ in
            guard let settingsURL = URL(string: UIApplication.openSettingsURLString),
                  UIApplication.shared.canOpenURL(settingsURL) else {
                return
            }
            UIApplication.shared.open(settingsURL)
        })
        present(alert, animated: true)
    }

    // MARK: - Actions

    @IBAction func btnBackAction(_ sender: Any) {
        handleBackAction()
    }

    @IBAction func btnCaptureAction(_ sender: Any) {
        let permissionStatus = AVCaptureDevice.authorizationStatus(for: .video)
        guard permissionStatus == .authorized else {
            checkCameraPermissionAndStartSession()
            return
        }

        if !isCameraSessionActive {
            startFaceSession()
            return
        }

        guard viewModel.validateBeforeCapture() else { return }
        captureFaceButton?.isEnabled = false
        faceManager.startCaptureOfValidatedFace()
    }

    private func handleBackAction() {
        stopFaceSession()
        if let nav = navigationController, nav.viewControllers.first != self {
            nav.popViewController(animated: true)
        } else if presentingViewController != nil {
            dismiss(animated: true)
        }
    }

    private func handleVerificationErrorAlert(
        title: String,
        message: String,
        canRetry: Bool,
        requiresReauthentication: Bool
    ) {
        stopFaceSession()

        if requiresReauthentication {
            showAlert(title: title, message: message) { [weak self] in
                self?.navigateToLogin()
            }
            return
        }

        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        if canRetry {
            alert.addAction(UIAlertAction(title: AppConstants.Face.Common.cancel, style: .cancel) { [weak self] _ in
                self?.handleBackAction()
            })
            alert.addAction(UIAlertAction(title: AppConstants.Face.Common.retry, style: .default) { [weak self] _ in
                self?.checkCameraPermissionAndStartSession()
            })
        } else {
            alert.addAction(UIAlertAction(title: AppConstants.Face.Common.ok, style: .default) { [weak self] _ in
                self?.handleBackAction()
            })
        }
        present(alert, animated: true)
    }

    private func completeFaceVerification(with message: String) {
        stopFaceSession()

        if let onFaceVerificationSuccess = onFaceVerificationSuccess {
            if let nav = navigationController, nav.viewControllers.first != self {
                nav.popViewController(animated: true)
                onFaceVerificationSuccess(message)
            } else if presentingViewController != nil {
                dismiss(animated: true) {
                    onFaceVerificationSuccess(message)
                }
            } else {
                onFaceVerificationSuccess(message)
            }
            return
        }

        handleBackAction()
    }

    private func navigateToLogin() {
        stopFaceSession()
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(
            withIdentifier: "LoginController"
        ) as? LoginController else {
            return
        }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }
}

// MARK: - FaceRegistrationDelegate

extension RegistrationController: FaceRegistrationDelegate {

    func faceRegistration(didUpdateQuality assessment: FaceQualityAssessment) {
        viewModel.updateQuality(assessment)
    }

    func faceRegistration(didCaptureFrame current: Int, total: Int) {
        faceStatusLabel?.text = AppConstants.Face.RegisterFace.capturingFaceProgress(current: current, total: total)
    }

    func faceRegistration(didSucceedWith result: FaceRegistrationResult) {
        captureFaceButton?.isEnabled = true
        viewModel.submitCapturedFace(result)
    }

    func faceRegistration(didFailWith error: FaceError) {
        captureFaceButton?.isEnabled = !viewModel.isLoading
        if case .cameraPermissionDenied = error {
            updateDeniedPermissionState()
            showCameraPermissionAlert()
            return
        }
        viewModel.handleFaceError(error)
    }
}

// MARK: - FaceVerificationDelegate

extension RegistrationController: FaceVerificationDelegate {

    func faceVerification(didUpdateQuality assessment: FaceQualityAssessment) {
        viewModel.updateQuality(assessment)
    }

    func faceVerification(didCaptureFrame current: Int, total: Int) {
        faceStatusLabel?.text = AppConstants.Face.Verification.capturingFrame(current: current, total: total)
    }

    func faceVerification(didCompleteWith result: FaceVerificationResult) {
        stopFaceSession()
        viewModel.handleLiveFaceVerificationResult(result)
    }

    func faceVerification(didFailWith error: FaceError) {
        stopFaceSession()
        if case .cameraPermissionDenied = error {
            updateDeniedPermissionState()
            showCameraPermissionAlert()
            return
        }
        viewModel.handleVerificationFaceError(error)
    }
}
