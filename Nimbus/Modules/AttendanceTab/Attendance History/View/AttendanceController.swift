//
//  AttendanceController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 28/11/26.
//

import UIKit

// MARK: - AttendanceController
class AttendanceController: UIViewController {

    // MARK: - Outlets
//    @IBOutlet weak var segmentView: UIView!
//    @IBOutlet weak var segmentOnSite: UISegmentedControl!
    @IBOutlet weak var lblAddressAttendance: UILabel!
    @IBOutlet weak var attendanceView: UIView!
    @IBOutlet weak var lblCheckOutTime: UILabel!
    @IBOutlet weak var lblCheckInTime: UILabel!
    @IBOutlet weak var btnCheckIn: UIButton!
    @IBOutlet weak var lblAttendanceStatus: UILabel!
    @IBOutlet weak var lblStatusPending: UILabel!
    @IBOutlet weak var lblMonths: UILabel!
    @IBOutlet weak var tblViewHistory: UITableView!
    @IBOutlet weak var calendarView: UIView!
    @IBOutlet var viewAttendacePresent: [UIView]!
    @IBOutlet weak var viewPresent: UIView!
    
    
    @IBOutlet weak var bottomView: UIView!
    @IBOutlet weak var btnCross: UIButton!
    @IBOutlet weak var lblAttendanceDate: UILabel!
    
    @IBOutlet weak var lblPunchInTime: UILabel!
    @IBOutlet weak var lblLocation: UILabel!
    @IBOutlet weak var lblPunchOutLocation: UILabel!
    @IBOutlet weak var lblPunchOutTime: UILabel!
    @IBOutlet weak var lblTotalTime: UILabel!
    @IBOutlet weak var timeView: UIView!
    @IBOutlet  weak var lblStatus: UILabel! 
    @IBOutlet weak var btnRegular: UIButton!
    
    
    // MARK: - Dependencies
    private var viewModel: AttendanceViewModelProtocol = AttendanceViewModel()
    private var locationService: LocationServiceProtocol = LocationManager.shared
    private var isFetchingLocationForAttendance = false

    // MARK: - Properties
    private var tblHistoryHeightConstraint: NSLayoutConstraint?
    private var commonCalendarView: CommonCalendarView!
    private var attendanceRecords: [String: AttendanceHistoryItem] = [:]
    
    private let btnPrevMonth = UIButton(type: .system)
    private let btnNextMonth = UIButton(type: .system)
    
    private lazy var dayKeyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone.current
        return formatter
    }()
    
    private lazy var attendanceTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
    
    private var historyList: [AttendanceHistoryItem] = []
    private var isBottomSheetVisible = false
    private var activeBottomSheetDate: Date?

    private lazy var bottomSheetDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd MMM yyyy"
        formatter.timeZone = TimeZone.current
        return formatter
    }()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
//        setupSegmentControl()
        setupTableView()
        setupCalendar()
        setupMonthNavigation()
        bindViewModel()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        syncAttendanceStateUI()
        viewModel.fetchAttendanceHistory(forMonthOf: commonCalendarView.currentPage)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        locationService.requestWhenInUseAuthorizationIfNeeded()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyCircularLegendDots()
        updateBottomSheetLayout()
    }

    // MARK: - Configuration
    func configure(
        viewModel: AttendanceViewModelProtocol,
        locationService: LocationServiceProtocol = LocationManager.shared
    ) {
        self.viewModel = viewModel
        self.locationService = locationService
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        view.backgroundColor = .systemBackground
        
        // Segment container
//        segmentView.layer.cornerRadius = 20
//        segmentView.clipsToBounds = true
//        segmentView.backgroundColor = UIColor(named: "card_surface") ?? UIColor(red: 0.945, green: 0.953, blue: 0.976, alpha: 1.0)
//        segmentOnSite.selectedSegmentIndex = 0 
        // Attendance Card
        attendanceView.layer.cornerRadius = 20
        attendanceView.clipsToBounds = true
        // Action Button
        btnCheckIn.layer.cornerRadius = 22
        btnCheckIn.clipsToBounds = true
        btnCheckIn.backgroundColor = UIColor(named: "royal_blue") ?? UIColor(red: 0.31, green: 0.28, blue: 0.90, alpha: 1.0)
        btnCheckIn.setTitle("Start new day", for: .normal)
        btnCheckIn.titleLabel?.font = UIFont(name: "Inter-Bold", size: 16) ?? UIFont.systemFont(ofSize: 16, weight: .bold)
        btnCheckIn.setTitleColor(.white, for: .normal)
        btnCheckIn.addTarget(self, action: #selector(btnCheckInAction(_:)), for: .touchUpInside)
        
        lblStatusPending.layer.cornerRadius = 12.5
        lblStatusPending.clipsToBounds = true
        lblStatusPending.textAlignment = .center
        // Calendar View
        calendarView.layer.cornerRadius = 16
        calendarView.clipsToBounds = true
        // Attendance Legend View
        viewPresent?.layer.cornerRadius = 16
        viewPresent?.clipsToBounds = true
        if viewPresent?.backgroundColor == nil {
            viewPresent?.backgroundColor = UIColor(named: "card_surface") ?? AppColors.cardSurface
        }
        applyLegendDotStyling()
        setupBottomSheetUI()
    }

    private func setupBottomSheetUI() {
        bottomView?.isHidden = true
        isBottomSheetVisible = false
        bottomView?.backgroundColor = AppColors.background
        bottomView?.layer.cornerRadius = 24
        bottomView?.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        bottomView?.addShadow(color: .black,opacity: 0.12,offset: CGSize(width: 0, height: -4),radius: 14)

        timeView?.backgroundColor = AppColors.cardSurface
        timeView?.layer.cornerRadius = 14
        timeView?.clipsToBounds = true

        btnRegular?.layer.cornerRadius = 12
        btnRegular?.clipsToBounds = true
        btnRegular?.backgroundColor = AppColors.royalBlue
        btnRegular?.setTitleColor(.white, for: .normal)
        btnRegular?.titleLabel?.font = UIFont(name: "Inter-SemiBold", size: 15) ?? UIFont.systemFont(ofSize: 15, weight: .semibold)

        btnCross?.tintColor = AppColors.textSecondary
        btnCross?.backgroundColor = AppColors.surfaceSecondary
        btnCross?.clipsToBounds = true
        btnCross?.addTarget(self, action: #selector(didTapCloseBottomView), for: .touchUpInside)
    }

    private func updateBottomSheetLayout() {
        if let bottomView = bottomView, !bottomView.bounds.isEmpty {
            bottomView.layer.shadowPath = UIBezierPath(
                roundedRect: bottomView.bounds,
                byRoundingCorners: [.topLeft, .topRight],
                cornerRadii: CGSize(width: 24, height: 24)
            ).cgPath
        }
        if let btnCross = btnCross {
            btnCross.layer.cornerRadius = min(btnCross.bounds.width, btnCross.bounds.height) / 2
        }
    }

    private func applyCircularLegendDots() {
        viewAttendacePresent?.forEach { dotView in
            dotView.layer.cornerRadius = min(dotView.bounds.width, dotView.bounds.height) / 2
            dotView.clipsToBounds = true
        }
    }

    private func applyLegendDotStyling() {
        let fallbackStatuses: [AttendanceStatus] = [.present, .leave, .absent, .holiday, .halfDay, .weekOff]
        viewAttendacePresent?.enumerated().forEach { index, dotView in
            let labelText = dotView.superview?.subviews
                .compactMap { $0 as? UILabel }
                .first?
                .text
            let resolvedStatus: AttendanceStatus
            if let labelText = labelText {
                let parsed = AttendanceStatus(apiValue: labelText)
                resolvedStatus = (parsed != .other) ? parsed : (index < fallbackStatuses.count ? fallbackStatuses[index] : .other)
            } else {
                resolvedStatus = index < fallbackStatuses.count ? fallbackStatuses[index] : .other
            }
            dotView.backgroundColor = resolvedStatus.textColor
        }
        applyCircularLegendDots()
    }
    
    // MARK: - Segment Control Setup
//    private func setupSegmentControl() {
////        segmentOnSite.selectedSegmentTintColor = .white
//        
//        let normalTextAttributes: [NSAttributedString.Key: Any] = [
//            .foregroundColor: UIColor(named: "text_muted") ?? UIColor.gray,
//            .font: UIFont(name: "Inter-SemiBold", size: 14) ?? UIFont.systemFont(ofSize: 14, weight: .semibold)
//        ]
//        let selectedTextAttributes: [NSAttributedString.Key: Any] = [
//            .foregroundColor: UIColor(named: "royal_blue") ?? UIColor(red: 0.31, green: 0.28, blue: 0.90, alpha: 1.0),
//            .font: UIFont(name: "Inter-Bold", size: 14) ?? UIFont.systemFont(ofSize: 14, weight: .bold)
//        ]
//        
////        segmentOnSite.setTitleTextAttributes(normalTextAttributes, for: .normal)
////        segmentOnSite.setTitleTextAttributes(selectedTextAttributes, for: .selected)
////        
////        segmentOnSite.addTarget(self, action: #selector(segmentValueChanged(_:)), for: .valueChanged)
//        
////        updateAttendanceMode(for: selectedAttendanceMode)
//    }

//    private var selectedAttendanceMode: AttendanceMode {
//        let index = segmentOnSite.selectedSegmentIndex
//        if index >= 0,
//           let title = segmentOnSite.titleForSegment(at: index)?
//            .trimmingCharacters(in: .whitespacesAndNewlines)
//            .uppercased(),
//           let mode = AttendanceMode(rawValue: title) {
//            return mode
//        }
//
//        switch index {
//        case 0:
//            return .office
//        case 1:
//            return .outdoor
//        case 2:
//            return .wfh
//        default:
//            return .office
//        }
//    }

//    private func updateAttendanceMode(for mode: AttendanceMode) {
//        switch mode {
//        case .office:
//            lblAttendanceStatus.text = "On-site attendance"
//            let unitLocation = SessionManager.shared.unitLocation?.trimmingCharacters(in: .whitespacesAndNewlines)
//            lblAddressAttendance.text = (unitLocation?.isEmpty == false) ? unitLocation : "Office Attendance"
//        case .outdoor:
//            lblAttendanceStatus.text = "Outdoor attendance"
//            lblAddressAttendance.text = "Outdoor duty location"
//        case .wfh:
//            lblAttendanceStatus.text = "Work from home"
//            lblAddressAttendance.text = "Home location is not tracked"
//        }
//    }
    
    // MARK: - Table View Setup
    private func setupTableView() {
        tblViewHistory.delegate = self
        tblViewHistory.dataSource = self
        tblViewHistory.separatorStyle = .none
        tblViewHistory.backgroundColor = .clear
        tblViewHistory.isScrollEnabled = false
        tblViewHistory.showsVerticalScrollIndicator = false
        
        // Dynamic height constraint so the outer scroll view handles all scrolling smoothly
        let rowHeight: CGFloat = 74
        let totalHeight = CGFloat(historyList.count) * rowHeight
        tblHistoryHeightConstraint = tblViewHistory.heightAnchor.constraint(equalToConstant: totalHeight)
        tblHistoryHeightConstraint?.isActive = true
    }
    
    // MARK: - Calendar Setup
    private func setupCalendar() {
        var config = CommonCalendarConfiguration.default
        config.showsHeader = false
        config.headerHeight = 0
        config.weekdayHeight = 26
        config.rowHeight = 36
        config.todayColor = UIColor(hex: "#EEF2FF")
        config.selectionColor = AppColors.royalBlue
        
        commonCalendarView = CommonCalendarView(configuration: config)
        commonCalendarView.translatesAutoresizingMaskIntoConstraints = false
        calendarView.addSubview(commonCalendarView)
        
        NSLayoutConstraint.activate([
            commonCalendarView.topAnchor.constraint(equalTo: calendarView.topAnchor, constant: 6),
            commonCalendarView.leadingAnchor.constraint(equalTo: calendarView.leadingAnchor, constant: 8),
            commonCalendarView.trailingAnchor.constraint(equalTo: calendarView.trailingAnchor, constant: -8),
            commonCalendarView.bottomAnchor.constraint(equalTo: calendarView.bottomAnchor, constant: -6)
        ])
        
        commonCalendarView.onDateSelected = { [weak self] date in
            self?.handleCalendarDateTap(date)
        }
        
        commonCalendarView.onMonthChanged = { [weak self] monthDate, title in
            self?.lblMonths.text = title
            self?.activeBottomSheetDate = nil
            self?.hideBottomView()
            self?.viewModel.fetchAttendanceHistory(forMonthOf: monthDate)
        }
        
        lblMonths.text = commonCalendarView.currentMonthTitle
        
        // Show today's status badge initially while keeping bottomView hidden until a date is tapped
        updateTopStatusBadge(for: Date())
    }
    
    private func setupMonthNavigation() {
        guard let superview = lblMonths.superview else { return }
        
        btnPrevMonth.setTitle("‹", for: .normal)
        btnPrevMonth.titleLabel?.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        btnPrevMonth.tintColor = AppColors.royalBlue
        btnPrevMonth.translatesAutoresizingMaskIntoConstraints = false
        btnPrevMonth.addTarget(self, action: #selector(didTapPrevMonth), for: .touchUpInside)
        
        btnNextMonth.setTitle("›", for: .normal)
        btnNextMonth.titleLabel?.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        btnNextMonth.tintColor = AppColors.royalBlue
        btnNextMonth.translatesAutoresizingMaskIntoConstraints = false
        btnNextMonth.addTarget(self, action: #selector(didTapNextMonth), for: .touchUpInside)
        
        superview.addSubview(btnPrevMonth)
        superview.addSubview(btnNextMonth)
        
        NSLayoutConstraint.activate([
            btnPrevMonth.centerYAnchor.constraint(equalTo: lblMonths.centerYAnchor),
            btnPrevMonth.leadingAnchor.constraint(equalTo: lblMonths.trailingAnchor, constant: 8),
            btnPrevMonth.widthAnchor.constraint(equalToConstant: 24),
            btnPrevMonth.heightAnchor.constraint(equalToConstant: 24),
            
            btnNextMonth.centerYAnchor.constraint(equalTo: lblMonths.centerYAnchor),
            btnNextMonth.leadingAnchor.constraint(equalTo: btnPrevMonth.trailingAnchor, constant: 4),
            btnNextMonth.widthAnchor.constraint(equalToConstant: 24),
            btnNextMonth.heightAnchor.constraint(equalToConstant: 24)
        ])
    }
    
    private func applyAttendanceHistory(_ items: [AttendanceHistoryItem]) {
        historyList = items
        tblHistoryHeightConstraint?.constant = CGFloat(items.count) * 74
        tblViewHistory.reloadData()

        var dateMap: [String: AttendanceHistoryItem] = [:]
        var highlights: [Date: CommonCalendarDateHighlight] = [:]

        for item in items where !item.dayKey.isEmpty {
            if dateMap[item.dayKey] == nil {
                dateMap[item.dayKey] = item
            }
            if let date = dayKeyFormatter.date(from: item.dayKey) {
                highlights[date] = CommonCalendarDateHighlight(
                    fillColor: item.status.backgroundColor,
                    textColor: item.status.textColor,
                    badgeText: item.status.badgeCode,
                    badgeColor: item.status.textColor
                )
            }
        }

        attendanceRecords = dateMap
        commonCalendarView.setDateHighlights(highlights)

        let selectedDate = commonCalendarView.selectedDate ?? Date()
        updateTopStatusBadge(for: selectedDate)

        if isBottomSheetVisible, let activeDate = activeBottomSheetDate {
            populateBottomView(for: activeDate)
        }
    }

    private func handleCalendarDateTap(_ date: Date) {
        updateTopStatusBadge(for: date)

        if isTodayOrPastDate(date) {
            populateBottomView(for: date)
            showBottomView()
        } else {
            activeBottomSheetDate = nil
            hideBottomView()
        }
    }

    private func isTodayOrPastDate(_ date: Date) -> Bool {
        let calendar = Calendar.current
        return calendar.startOfDay(for: date) <= calendar.startOfDay(for: Date())
    }

    private func updateTopStatusBadge(for date: Date) {
        let key = dayKeyFormatter.string(from: date)
        if let record = attendanceRecords[key] {
            updateStatusBadge(text: record.statusText, textColor: record.status.textColor, backgroundColor: record.status.backgroundColor)
        } else if Calendar.current.isDateInToday(date) {
            updateStatusBadge(text: "Today: Pending", textColor: UIColor(named: "approved") ?? UIColor(red: 0.08, green: 0.50, blue: 0.24, alpha: 1.0), backgroundColor: UIColor(named: "approve_background") ?? UIColor(red: 0.86, green: 0.96, blue: 0.89, alpha: 1.0))
        } else {
            let isWeekend = Calendar.current.isDateInWeekend(date)
            updateStatusBadge(text: isWeekend ? "Weekend" : "No record", textColor: AppColors.textSecondary, backgroundColor: AppColors.surfaceSecondary)
        }
    }

    private func populateBottomView(for date: Date) {
        activeBottomSheetDate = date
        let key = dayKeyFormatter.string(from: date)

        if let record = attendanceRecords[key] {
            lblAttendanceDate?.text = record.attendanceDateText
            lblStatus?.text = record.statusText
            lblStatus?.textColor = record.status.textColor
            lblPunchInTime?.text = record.checkInTimeText
            lblLocation?.text = record.checkInLocation
            lblPunchOutTime?.text = record.checkOutTimeText
            lblPunchOutLocation?.text = record.checkOutLocation
            lblTotalTime?.text = record.totalWorkingTimeText
            return
        }

        lblAttendanceDate?.text = bottomSheetDateFormatter.string(from: date)

        if Calendar.current.isDateInToday(date) {
            let checkInDate = viewModel.todayCheckInTime
            let checkOutDate = viewModel.todayCheckOutTime

            lblStatus?.text = checkInDate != nil ? "Present" : "Pending"
            lblStatus?.textColor = checkInDate != nil ? AppColors.approvedGreen : AppColors.amberText
            lblPunchInTime?.text = checkInDate.map { attendanceTimeFormatter.string(from: $0) } ?? "--:--"
            lblLocation?.text = "--"
            lblPunchOutTime?.text = checkOutDate.map { attendanceTimeFormatter.string(from: $0) } ?? "--:--"
            lblPunchOutLocation?.text = "--"

            if let checkInDate = checkInDate, let checkOutDate = checkOutDate {
                let totalMinutes = max(0, Int(checkOutDate.timeIntervalSince(checkInDate) / 60))
                lblTotalTime?.text = String(format: "%02dh %02dm", totalMinutes / 60, totalMinutes % 60)
            } else {
                lblTotalTime?.text = "--"
            }
        } else {
            let isWeekend = Calendar.current.isDateInWeekend(date)
            lblStatus?.text = isWeekend ? "Weekend" : "No record"
            lblStatus?.textColor = AppColors.textSecondary
            lblPunchInTime?.text = "--:--"
            lblLocation?.text = "--"
            lblPunchOutTime?.text = "--:--"
            lblPunchOutLocation?.text = "--"
            lblTotalTime?.text = "--"
        }
    }

    private func showBottomView() {
        guard let bottomView = bottomView else { return }
        isBottomSheetVisible = true

        if bottomView.isHidden {
            bottomView.layer.removeAllAnimations()
            bottomView.isHidden = false
            bottomView.alpha = 0
            bottomView.transform = CGAffineTransform(translationX: 0, y: 24)
            UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseOut]) {
                bottomView.alpha = 1
                bottomView.transform = .identity
            }
        } else {
            bottomView.alpha = 1
            bottomView.transform = .identity
        }
    }

    private func hideBottomView(animated: Bool = true) {
        guard let bottomView = bottomView else { return }
        isBottomSheetVisible = false
        guard !bottomView.isHidden else { return }

        if !animated {
            bottomView.layer.removeAllAnimations()
            bottomView.isHidden = true
            bottomView.alpha = 1
            bottomView.transform = .identity
            return
        }

        UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseInOut]) {
            bottomView.alpha = 0
            bottomView.transform = CGAffineTransform(translationX: 0, y: 24)
        } completion: { [weak self] _ in
            guard let self = self, !self.isBottomSheetVisible else { return }
            bottomView.isHidden = true
            bottomView.alpha = 1
            bottomView.transform = .identity
        }
    }
    
    private func updateStatusBadge(text: String, textColor: UIColor, backgroundColor: UIColor) {
        lblStatusPending.text = text
        lblStatusPending.textColor = textColor
        lblStatusPending.backgroundColor = backgroundColor
    }
    
    // MARK: - ViewModel Binding
    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.refreshCheckInButtonState()
            if isLoading {
                self.showLoadingHUD(message: self.viewModel.loadingMessage)
            } else if !self.isFetchingLocationForAttendance {
                self.hideLoadingHUD()
            }
        }
        
        viewModel.onHistoryUpdated = { [weak self] items in
            self?.applyAttendanceHistory(items)
        }
        
        viewModel.onCheckInSuccess = { [weak self] message, locationInfo in
            guard let self = self else { return }
            self.lblCheckInTime.text = self.attendanceTimeFormatter.string(from: self.viewModel.todayCheckInTime ?? Date())
            self.updateAttendanceLocationLabel(with: locationInfo)
            self.refreshCheckInButtonState()
            self.viewModel.fetchAttendanceHistory(forMonthOf: self.commonCalendarView.currentPage)
            self.showAlert(title: "Checked In", message: message)
        }
        
        viewModel.onCheckOutSuccess = { [weak self] message, locationInfo in
            guard let self = self else { return }
            self.lblCheckOutTime.text = self.attendanceTimeFormatter.string(from: self.viewModel.todayCheckOutTime ?? Date())
            self.updateAttendanceLocationLabel(with: locationInfo)
            self.refreshCheckInButtonState()
            self.viewModel.fetchAttendanceHistory(forMonthOf: self.commonCalendarView.currentPage)
            self.showAlert(title: "Checked Out", message: message)
        }
        
        viewModel.onErrorOccurred = { [weak self] title, message, requiresReauthentication in
            guard let self = self else { return }
            self.showAlert(title: title, message: message) { [weak self] in
                if requiresReauthentication {
                    self?.navigateToLogin()
                }
            }
        }
        
        syncAttendanceStateUI()
    }
    
    private func syncAttendanceStateUI() {
        lblCheckInTime.text = viewModel.todayCheckInTime.map { attendanceTimeFormatter.string(from: $0) } ?? "--:--"
        lblCheckOutTime.text = viewModel.todayCheckOutTime.map { attendanceTimeFormatter.string(from: $0) } ?? "--:--"
        refreshCheckInButtonState()
    }
    
    private func updateAttendanceLocationLabel(with locationInfo: CurrentLocationInfo) {
        if let address = locationInfo.address?.trimmingCharacters(in: .whitespacesAndNewlines),
           !address.isEmpty {
            lblAddressAttendance.text = address
        } else {
            lblAddressAttendance.text = locationInfo.formattedCoordinates
        }
    }
    
    private func refreshCheckInButtonState() {
        let shouldEnable = !viewModel.isLoading && !isFetchingLocationForAttendance
        let buttonTitle = viewModel.isCheckedIn ? "Check Out" : "Start new day"
        btnCheckIn?.setTitle(buttonTitle, for: .normal)
        btnCheckIn?.isEnabled = shouldEnable
        btnCheckIn?.alpha = shouldEnable ? 1.0 : 0.6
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
    
    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else { return }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }
    
    // MARK: - Actions
    @objc private func didTapPrevMonth() {
        commonCalendarView.goToPreviousMonth()
    }
    
    @objc private func didTapNextMonth() {
        commonCalendarView.goToNextMonth()
    }
    
    @objc private func didTapCloseBottomView() {
        activeBottomSheetDate = nil
        if let selectedDate = commonCalendarView.selectedDate {
            commonCalendarView.deselectDate(selectedDate)
        }
        hideBottomView()
    }

    private func currentBottomSheetRegularizationData() -> (attendanceDateText: String, checkInTimeText: String, checkOutTimeText: String) {
        if let activeDate = activeBottomSheetDate {
            let key = dayKeyFormatter.string(from: activeDate)
            if let record = attendanceRecords[key] {
                return (record.attendanceDateText, record.checkInTimeText, record.checkOutTimeText)
            }

            let dateText = bottomSheetDateFormatter.string(from: activeDate)
            if Calendar.current.isDateInToday(activeDate) {
                let inTime = viewModel.todayCheckInTime.map { attendanceTimeFormatter.string(from: $0) } ?? "--:--"
                let outTime = viewModel.todayCheckOutTime.map { attendanceTimeFormatter.string(from: $0) } ?? "--:--"
                return (dateText, inTime, outTime)
            }
            return (dateText, "--:--", "--:--")
        }

        let fallbackDate = lblAttendanceDate?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackIn = lblPunchInTime?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackOut = lblPunchOutTime?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (
            (fallbackDate?.isEmpty == false) ? fallbackDate! : bottomSheetDateFormatter.string(from: Date()),
            (fallbackIn?.isEmpty == false) ? fallbackIn! : "--:--",
            (fallbackOut?.isEmpty == false) ? fallbackOut! : "--:--"
        )
    }

    @IBAction func btnRegAction(_ sender: Any) {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let regularizationVC = targetStoryboard.instantiateViewController(
            withIdentifier: "NewRegulaizationController"
        ) as? NewRegulaizationController else { return }

        let prefill = currentBottomSheetRegularizationData()
        regularizationVC.configurePrefill(
            attendanceDateText: prefill.attendanceDateText,
            checkInTimeText: prefill.checkInTimeText,
            checkOutTimeText: prefill.checkOutTimeText
        )

        if let navigationController = navigationController {
            navigationController.pushViewController(regularizationVC, animated: true)
        } else {
            regularizationVC.modalPresentationStyle = .fullScreen
            present(regularizationVC, animated: true)
        }
    }
    //    @objc private func segmentValueChanged(_ sender: UISegmentedControl) {
//        updateAttendanceMode(for: selectedAttendanceMode)
//    }
    
    @IBAction func btnCheckInAction(_ sender: UIButton) {
        guard !viewModel.isLoading, !isFetchingLocationForAttendance else { return }

        let shouldCheckOut = viewModel.isCheckedIn
        if !shouldCheckOut {
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "AttendanceMarkController") as? AttendanceMarkController {
                navigationController?.pushViewController(vc, animated: true)
            }
            return
        }

        isFetchingLocationForAttendance = true
        refreshCheckInButtonState()
        showLoadingHUD(message: "Fetching current location...")

        locationService.requestCurrentLocation { [weak self] result in
            guard let self = self else { return }
            self.isFetchingLocationForAttendance = false
            self.refreshCheckInButtonState()

            switch result {
            case .success(let locationInfo):
                self.viewModel.checkOut(with: locationInfo)
                if !self.viewModel.isLoading {
                    self.hideLoadingHUD()
                }

            case .failure(let error):
                self.hideLoadingHUD()
                self.handleLocationError(error)
            }
        }
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate
extension AttendanceController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return historyList.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "HistoryTableViewCell",for: indexPath) as? HistoryTableViewCell else {return UITableViewCell()}
        
        let item = historyList[indexPath.row]
        cell.configure(with: item)
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 74
    }
}

