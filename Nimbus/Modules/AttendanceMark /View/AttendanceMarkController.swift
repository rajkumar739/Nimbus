//
//  AttendanceMarkController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 17/12/26.
//

import UIKit

class AttendanceMarkController: UIViewController {

    // MARK: - IBOutlets - Header Section
    @IBOutlet weak var headerView: UIView!
    @IBOutlet weak var btnBack: UIButton!
    @IBOutlet weak var lblHeaderTitle: UILabel!
    @IBOutlet weak var modeView: UIView!
    @IBOutlet weak var lblHeaderSubtitle: UILabel!
    @IBOutlet weak var segmentAttendance: UISegmentedControl!

    // MARK: - IBOutlets - Attendance Card (Live Time & Location)
    @IBOutlet weak var scrollContainerView: UIView!
    @IBOutlet weak var markView: UIView!
    @IBOutlet weak var lblCurrentTime: UILabel!
    @IBOutlet weak var lblCurrentDate: UILabel!
    @IBOutlet weak var inActiveView: UIView!
    @IBOutlet weak var statusDot: UIView!
    @IBOutlet weak var lblStatus: UILabel!
    @IBOutlet weak var viewDivider: UIView!
    @IBOutlet weak var imgLocationPin: UIImageView!
    @IBOutlet weak var lblCurrentLocation: UILabel!
    @IBOutlet weak var lblAddress: UILabel!

    // MARK: - IBOutlets - Face Verification Card
    @IBOutlet weak var verifyView: UIView!
    @IBOutlet weak var imgVerifyFace: UIImageView!
    @IBOutlet weak var lblVerifyFace: UILabel!
    @IBOutlet weak var lblTapFace: UILabel!
    @IBOutlet weak var btnPunchIn: UIButton!

    // MARK: - Configuration & State
    var attendanceMode: AttendanceMode = .office {
        didSet {
            viewModel.selectedMode = attendanceMode
            customModeText = nil
            if isViewLoaded {
                syncSegmentSelectionWithMode()
            }
        }
    }

    var attendanceModeText: String {
        get { customModeText ?? viewModel.modeDisplayText }
        set {
            customModeText = newValue
        }
    }

    var isPunchedIn: Bool = false {
        didSet {
            viewModel.setManualPunchedInFallback(isPunchedIn)
            if isViewLoaded {
                updateStatusBadge()
            }
        }
    }

    var currentAddressText: String? {
        didSet {
            if isViewLoaded, let text = currentAddressText, !text.isEmpty {
                lblAddress?.text = text
            }
        }
    }

    var onVerifyFaceTapped: (() -> Void)?

    // MARK: - Private Properties
    private var viewModel: AttendanceMarkViewModelProtocol = AttendanceMarkViewModel()
    private var customModeText: String?
    private var clockTimer: Timer?
    private let locationService: LocationServiceProtocol = LocationManager.shared
    private var currentLocationInfo: CurrentLocationInfo?
    private var punchInSuccessMessage: String?
    private var punchOutSuccessMessage: String?
    private var isFaceVerified: Bool = false
    private var faceVerifiedMessage: String?

    private lazy var timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "hh:mm a"
        formatter.amSymbol = "am"
        formatter.pmSymbol = "pm"
        return formatter
    }()

    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEEE, d MMM yyyy"
        return formatter
    }()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        viewModel.selectedMode = attendanceMode
        setupUI()
        setupActions()
        bindViewModel()
        updateDateTime()
        fetchCurrentLocationIfNeeded()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        startClockTimer()
        viewModel.fetchAttendanceStatus()
    }

    func configure(viewModel: AttendanceMarkViewModelProtocol) {
        self.viewModel = viewModel
        self.attendanceMode = viewModel.selectedMode
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopClockTimer()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyCornerRadiiAndShadows()
    }

    deinit {
        stopClockTimer()
    }

    // MARK: - UI Setup
    func setupUI() {
        let screenBackground = UIColor(named: "background_screen") ?? AppColors.surface
        view.backgroundColor = screenBackground
        headerView?.backgroundColor = screenBackground
        scrollContainerView?.backgroundColor = screenBackground

        setupHeaderSection()
        setupAttendanceCard()
        setupVerifyFaceCard()
        updateStatusBadge()
    }

    private func setupHeaderSection() {
        btnBack?.backgroundColor = .clear
        btnBack?.tintColor = AppColors.textPrimary
        let backConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        let backImage = UIImage(systemName: "arrow.left", withConfiguration: backConfig)
            ?? UIImage(systemName: "chevron.left", withConfiguration: backConfig)
        btnBack?.setImage(backImage, for: .normal)
        btnBack?.accessibilityLabel = "Back"

        lblHeaderTitle?.font = AppFonts.title3
        lblHeaderTitle?.textColor = AppColors.textPrimary
        lblHeaderTitle?.numberOfLines = 2
        lblHeaderTitle?.adjustsFontSizeToFitWidth = true
        lblHeaderTitle?.minimumScaleFactor = 0.72

        setupSegmentedControl()

        lblHeaderSubtitle?.text = "Your attendance will be marked from here at\nthis time."
        lblHeaderSubtitle?.font = AppFonts.subheadline
        lblHeaderSubtitle?.textColor = AppColors.textSecondary
        lblHeaderSubtitle?.textAlignment = .center
        lblHeaderSubtitle?.numberOfLines = 0

        btnPunchIn?.setCornerRadius(18)
        btnPunchIn?.isHidden = false
    }

    private func setupSegmentedControl() {
        segmentAttendance?.applyNimbusSegmentStyle()
        segmentAttendance?.tintColor = AppColors.royalBlue
        syncSegmentSelectionWithMode()
    }

    private func syncSegmentSelectionWithMode() {
        guard let segmentAttendance = segmentAttendance else { return }
        let targetIndex: Int
        switch attendanceMode {
        case .office:
            targetIndex = 0
        case .outdoor:
            targetIndex = 1
        case .wfh:
            targetIndex = 2
        }

        if targetIndex >= 0,
           targetIndex < segmentAttendance.numberOfSegments,
           segmentAttendance.selectedSegmentIndex != targetIndex {
            segmentAttendance.selectedSegmentIndex = targetIndex
        }
    }

    private func setupAttendanceCard() {
        markView?.backgroundColor = AppColors.background
        markView?.setBorder(width: 1, color: AppColors.border.withAlphaComponent(0.65))

        lblCurrentTime?.font = AppFonts.custom(.bold, size: 28)
        lblCurrentTime?.textColor = AppColors.textPrimary

        lblCurrentDate?.font = AppFonts.subheadline
        lblCurrentDate?.textColor = AppColors.textSecondary

        statusDot?.layer.masksToBounds = true
        lblStatus?.font = AppFonts.captionSemiBold

        viewDivider?.backgroundColor = AppColors.separator
        lblCurrentLocation?.text = "Current Location"
        lblCurrentLocation?.font = AppFonts.custom(.semiBold, size: 14)
        lblCurrentLocation?.textColor = AppColors.royalBlue

        lblAddress?.text = currentAddressText ?? "Fetching current location..."
        lblAddress?.font = AppFonts.custom(.regular, size: 13.5)
        lblAddress?.textColor = AppColors.textSecondary
        lblAddress?.numberOfLines = 0
    }

    private func setupVerifyFaceCard() {
        verifyView?.backgroundColor = AppColors.background
        verifyView?.setBorder(width: 1.5, color: AppColors.royalBlue)
        verifyView?.isUserInteractionEnabled = true

        lblVerifyFace?.font = AppFonts.title3
        lblVerifyFace?.textAlignment = .center
        lblVerifyFace?.numberOfLines = 0

        lblTapFace?.font = AppFonts.subheadline
        lblTapFace?.textColor = AppColors.textSecondary
        lblTapFace?.textAlignment = .center
        lblTapFace?.numberOfLines = 0

        applyVerifyCardNeedsVerificationState(isPunchedIn: false)
    }

    private func applyVerifyCardNeedsVerificationState(isPunchedIn: Bool) {
        let faceConfig = UIImage.SymbolConfiguration(pointSize: 54, weight: .regular)
        let faceImage = UIImage(systemName: "person.fill.viewfinder", withConfiguration: faceConfig)
            ?? UIImage(systemName: "faceid", withConfiguration: faceConfig)
            ?? UIImage(named: "face")
        imgVerifyFace?.image = faceImage
        imgVerifyFace?.tintColor = AppColors.royalBlue
        imgVerifyFace?.contentMode = .scaleAspectFit

        verifyView?.setBorder(width: 1.5, color: AppColors.royalBlue)
        verifyView?.isUserInteractionEnabled = true

        lblVerifyFace?.text = "Verify Face"
        lblVerifyFace?.textColor = AppColors.textPrimary
        lblTapFace?.text = isPunchedIn
            ? "Tap to verify your face for punch out"
            : "Tap to start face verification"
        lblTapFace?.textColor = AppColors.textSecondary
    }

    private func applyVerifyCardFaceVerifiedState(isPunchedIn: Bool) {
        let successConfig = UIImage.SymbolConfiguration(pointSize: 54, weight: .medium)
        imgVerifyFace?.image = UIImage(systemName: "checkmark.circle.fill", withConfiguration: successConfig)
        imgVerifyFace?.tintColor = AppColors.approvedGreen
        imgVerifyFace?.contentMode = .scaleAspectFit

        verifyView?.setBorder(width: 1.5, color: AppColors.approvedGreen)
        verifyView?.isUserInteractionEnabled = false

        lblVerifyFace?.text = faceVerifiedMessage ?? "Face verified successfully"
        lblVerifyFace?.textColor = AppColors.approvedGreen
        lblTapFace?.text = isPunchedIn
            ? "Tap Punch Out below to complete your attendance"
            : "Tap Punch In below to mark your attendance"
        lblTapFace?.textColor = AppColors.textSecondary
    }

    private func applyVerifyCardPunchedOutState() {
        let outConfig = UIImage.SymbolConfiguration(pointSize: 54, weight: .medium)
        imgVerifyFace?.image = UIImage(systemName: "checkmark.circle.fill", withConfiguration: outConfig)
        imgVerifyFace?.tintColor = AppColors.amberText
        imgVerifyFace?.contentMode = .scaleAspectFit

        verifyView?.setBorder(width: 1.5, color: AppColors.amberText)
        verifyView?.isUserInteractionEnabled = false

        lblVerifyFace?.text = "Punched Out"
        lblVerifyFace?.textColor = AppColors.amberText
        lblTapFace?.text = punchOutSuccessMessage ?? "Attendance completed for today"
        lblTapFace?.textColor = AppColors.textSecondary
    }

    private func applyCornerRadiiAndShadows() {
        if let modeView = modeView {
            modeView.layer.cornerRadius = 12
            modeView.layer.masksToBounds = true
        }

        if let markView = markView {
            markView.layer.cornerRadius = 18
            markView.addShadow(color: .black, opacity: 0.05, offset: CGSize(width: 0, height: 4), radius: 12)
            markView.layer.shadowPath = UIBezierPath(roundedRect: markView.bounds, cornerRadius: 18).cgPath
        }

        if let inActiveView = inActiveView {
            inActiveView.layer.cornerRadius = inActiveView.bounds.height / 2
            inActiveView.layer.masksToBounds = true
        }

        if let statusDot = statusDot {
            statusDot.layer.cornerRadius = statusDot.bounds.height / 2
        }

        if let verifyView = verifyView {
            verifyView.layer.cornerRadius = 18
            verifyView.addShadow(color: AppColors.royalBlue, opacity: 0.08, offset: CGSize(width: 0, height: 6), radius: 14)
            verifyView.layer.shadowPath = UIBezierPath(roundedRect: verifyView.bounds, cornerRadius: 18).cgPath
        }
    }

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.btnPunchIn?.isEnabled = !isLoading
            self.btnPunchIn?.alpha = isLoading ? 0.65 : 1.0
            if isLoading {
                self.showLoadingHUD(message: self.viewModel.loadingMessage)
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onStatusUpdated = { [weak self] in
            self?.updateStatusBadge()
        }

        viewModel.onPunchInSuccess = { [weak self] message in
            guard let self = self else { return }
            self.isFaceVerified = false
            self.faceVerifiedMessage = nil
            self.punchOutSuccessMessage = nil
            self.punchInSuccessMessage = message
            self.updateStatusBadge()
            self.showAlert(title: "Punched In", message: message)
        }

        viewModel.onPunchOutSuccess = { [weak self] message in
            guard let self = self else { return }
            self.isFaceVerified = false
            self.faceVerifiedMessage = nil
            self.punchInSuccessMessage = nil
            self.punchOutSuccessMessage = message
            self.updateStatusBadge()
            self.showAlert(title: "Punched Out", message: message)
        }

        viewModel.onErrorOccurred = { [weak self] title, message, requiresReauthentication in
            guard let self = self else { return }
            self.showAlert(title: title, message: message) { [weak self] in
                if requiresReauthentication {
                    self?.navigateToLogin()
                }
            }
        }
    }

    private func updateStatusBadge() {
        let display = viewModel.punchStatusDisplay
        statusDot?.backgroundColor = display.dotColor
        lblStatus?.text = display.text
        lblStatus?.textColor = display.textColor
        inActiveView?.backgroundColor = display.backgroundColor

        if display.isPunchedOut {
            applyVerifyCardPunchedOutState()
            btnPunchIn?.isHidden = true
            return
        }

        if isFaceVerified {
            applyVerifyCardFaceVerifiedState(isPunchedIn: display.isPunchedIn)
        } else {
            applyVerifyCardNeedsVerificationState(isPunchedIn: display.isPunchedIn)
        }

        btnPunchIn?.isHidden = false
        btnPunchIn?.setTitle(
            display.isPunchedIn ? AppConstants.Face.Attendance.punchOut : AppConstants.Face.Attendance.punchIn,
            for: .normal
        )
        btnPunchIn?.isEnabled = !viewModel.isLoading
        btnPunchIn?.alpha = viewModel.isLoading ? 0.65 : 1.0
    }

    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else {
            return
        }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }

    // MARK: - Actions
    private func setupActions() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleVerifyFaceTap))
        verifyView?.addGestureRecognizer(tapGesture)
        segmentAttendance?.addTarget(self, action: #selector(handleSegmentSelectionChanged), for: .valueChanged)
    }

    @IBAction func btnBackAction(_ sender: UIButton) {
        if let navigationController = navigationController, navigationController.viewControllers.count > 1 {
            navigationController.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }

    @IBAction func btnPunchInAction(_ sender: Any) {
        let display = viewModel.punchStatusDisplay
        guard !display.isPunchedOut else { return }

        guard isFaceVerified else {
            showFaceVerificationRequiredAlert()
            return
        }

        if display.isPunchedIn {
            viewModel.punchOut(with: currentLocationInfo)
        } else {
            viewModel.punchIn(with: currentLocationInfo)
        }
    }

    private func showFaceVerificationRequiredAlert() {
        let alert = UIAlertController(
            title: "Face Verification Required",
            message: AppConstants.Face.Attendance.pleaseVerifyFaceFirst,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: AppConstants.Face.Common.cancel, style: .cancel))
        alert.addAction(UIAlertAction(title: "Verify Face", style: .default) { [weak self] _ in
            self?.handleVerifyFaceTap()
        })
        present(alert, animated: true)
    }

    @IBAction func segmentAttendanceAction(_ sender: Any) {
        handleSegmentSelectionChanged()
    }

    @objc private func handleSegmentSelectionChanged() {
        guard let segmentAttendance = segmentAttendance else { return }
        let index = segmentAttendance.selectedSegmentIndex
        let selectedTitle = segmentAttendance.titleForSegment(at: index)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        let resolvedMode: AttendanceMode
        if let selectedTitle = selectedTitle, let modeFromTitle = AttendanceMode(rawValue: selectedTitle) {
            resolvedMode = modeFromTitle
        } else {
            switch index {
            case 1:
                resolvedMode = .outdoor
            case 2:
                resolvedMode = .wfh
            default:
                resolvedMode = .office
            }
        }

        if attendanceMode != resolvedMode {
            attendanceMode = resolvedMode
        } else {
            viewModel.selectedMode = resolvedMode
        }
    }

    @objc private func handleVerifyFaceTap() {
        guard !viewModel.punchStatusDisplay.isPunchedOut,
              !isFaceVerified else {
            return
        }

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        UIView.animate(withDuration: 0.1, animations: {
            self.verifyView?.transform = CGAffineTransform(scaleX: 0.97, y: 0.97)
        }, completion: { _ in
            UIView.animate(withDuration: 0.15) {
                self.verifyView?.transform = .identity
            }
        })

        if let onVerifyFaceTapped = onVerifyFaceTapped {
            onVerifyFaceTapped()
            return
        }

        navigateToRegistration()
    }

    private func navigateToRegistration() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let registrationVC = targetStoryboard.instantiateViewController(withIdentifier: "RegistrationController") as? RegistrationController else {
            return
        }
        registrationVC.isFaceVerificationMode = true
        registrationVC.onFaceVerificationSuccess = { [weak self] message in
            self?.handleFaceVerificationSuccess(message: message)
        }

        if let navigationController = navigationController {
            navigationController.pushViewController(registrationVC, animated: true)
        } else {
            registrationVC.modalPresentationStyle = .fullScreen
            present(registrationVC, animated: true)
        }
    }

    private func handleFaceVerificationSuccess(message: String) {
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        isFaceVerified = true
        faceVerifiedMessage = trimmedMessage.isEmpty ? "Face verified successfully" : trimmedMessage
        updateStatusBadge()
    }

    // MARK: - Live Clock & Location
    private func startClockTimer() {
        stopClockTimer()
        updateDateTime()
        clockTimer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            self?.updateDateTime()
        }
    }

    private func stopClockTimer() {
        clockTimer?.invalidate()
        clockTimer = nil
    }

    private func updateDateTime() {
        let now = Date()
        lblCurrentTime?.text = timeFormatter.string(from: now)
        lblCurrentDate?.text = dateFormatter.string(from: now)
    }

    private func fetchCurrentLocationIfNeeded() {
        guard currentAddressText == nil else { return }

        locationService.requestCurrentLocation { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let info):
                self.currentLocationInfo = info
                let resolvedAddress = info.address?.trimmingCharacters(in: .whitespacesAndNewlines)
                self.lblAddress?.text = (resolvedAddress?.isEmpty == false)
                    ? resolvedAddress
                    : info.formattedCoordinates
            case .failure(let error):
                self.lblAddress?.text = error.localizedDescription
            }
        }
    }
}
