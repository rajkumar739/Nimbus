//
//  LeaveApplyController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 30/11/26.
//

import UIKit
import UniformTypeIdentifiers

class LeaveApplyController: UIViewController {
    
    // MARK: - Outlets
    
    @IBOutlet weak var lblLeaveAvailable: UILabel!
    @IBOutlet weak var viewLeave: UIView!
    @IBOutlet weak var txtFieldLeaveType: UITextField!
    @IBOutlet weak var txtFieldFormDate: UITextField!
    @IBOutlet weak var txtFieldToDate: UITextField!
    @IBOutlet weak var txtViewReason: UITextView!
    @IBOutlet weak var lblAttachmentName: UILabel!
    @IBOutlet weak var btnBrowse: UIButton!
    @IBOutlet weak var btnSubmit: UIButton!
    
    @IBOutlet weak var viewLeaveType: UIView!
    @IBOutlet weak var tblViewLeaveType: UITableView!
    
    @IBOutlet weak var leaveBalanceView: UIView!
    
    @IBOutlet weak var lblLeaveTotalBal: UILabel!
    @IBOutlet weak var lblWeekOffBal: UILabel!
    @IBOutlet weak var lblHoildayBal: UILabel!
    
    @IBOutlet weak var viewCalendarContainer: UIView!
    @IBOutlet weak var stackViewCalendars: UIStackView!
    @IBOutlet weak var viewCalendar1: UIView!
    @IBOutlet weak var viewCalendar2: UIView! 
    
    // MARK: - Properties

    private enum DateFieldFocus {
        case none
        case from
        case to
    }

    private enum CalendarSide {
        case left
        case right
    }

    private struct CalendarPane {
        let containerView: UIView
        let monthLabel: UILabel
        let navButton: UIButton
        let calendarView: CommonCalendarView
    }
    
    private var viewModel: LeaveApplyViewModelProtocol = LeaveApplyViewModel()
    
    private let leaveTypes = ["Casual Leave", "Earned Leave","ComOff Leave","Paternity Leave","Maternity Leave","Restricted Leave","Accumulate"]
    private var leaveBalancesByCardKey: [String: String] = [:]
    private weak var leaveTypeChevronLabel: UILabel?
    
    private var selectedFromDate: Date?
    private var selectedToDate: Date?
    private var selectedAttachmentFile: MultipartFormFile?

    private var leftCalendarPane: CalendarPane?
    private var rightCalendarPane: CalendarPane?
    private var activeDateFocus: DateFieldFocus = .none
    private lazy var displayedBaseMonth: Date = currentMonthStart

    private weak var rangePanGesture: UIPanGestureRecognizer?
    private var dragInitialTouchPoint: CGPoint?
    private var dragAnchorDate: Date?
    private var lastDraggedDate: Date?
    private var lastInteractedDate: Date?

    private let lblCalendarSummary = UILabel()
    private let btnCalendarClear = UIButton(type: .system)
    private let btnCalendarDone = UIButton(type: .system)
    
    private let placeholderReason = "Enter reason for leave..."
    
    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy"
        return formatter
    }()

    private lazy var compactMonthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM yyyy"
        return formatter
    }()

    private lazy var summaryDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd MMM"
        return formatter
    }()

    private var todayStartOfDay: Date {
        return Calendar.current.startOfDay(for: Date())
    }

    private var currentMonthStart: Date {
        let cal = Calendar.current
        return cal.date(from: cal.dateComponents([.year, .month], from: todayStartOfDay)) ?? todayStartOfDay
    }

    private var maxSelectableDate: Date {
        return Calendar.current.date(byAdding: .year, value: 2, to: todayStartOfDay) ?? todayStartOfDay
    }

    private var latestBaseMonthStart: Date {
        let cal = Calendar.current
        let maxMonth = cal.date(from: cal.dateComponents([.year, .month], from: maxSelectableDate)) ?? currentMonthStart
        return cal.date(byAdding: .month, value: -1, to: maxMonth) ?? currentMonthStart
    }
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        updateLeaveBalances(viewModel.leaveCards)
        setupUI()
        setupLeaveTypeDropdown()
        setupCalendarDropdown()
        setupTraitChangeObserver()
        setupTextView()
        setupTapToDismissKeyboard()
        setupKeyboardObservers()
        bindViewModel()
        viewModel.fetchEmployeeCalendar(forBaseMonth: currentMonthStart)
        if parent == nil {
            viewModel.fetchLeaveBalances()
        }
    }
    
    // MARK: - Configuration
    
    func configure(viewModel: LeaveApplyViewModelProtocol) {
        self.viewModel = viewModel
    }

    func updateLeaveBalances(_ cards: [LeaveBalanceCardItem]) {
        var mapped: [String: String] = [:]
        for card in cards {
            mapped[Self.normalizedBalanceKey(card.title)] = card.balance
        }
        leaveBalancesByCardKey = mapped
        updateSelectedLeaveAvailableBadge()
        if isViewLoaded {
            tblViewLeaveType?.reloadData()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        lblLeaveAvailable.layer.cornerRadius = lblLeaveAvailable.bounds.height / 2
        btnSubmit.layer.cornerRadius = btnSubmit.bounds.height / 2
        if let btnBrowse = btnBrowse {
            btnBrowse.layer.cornerRadius = btnBrowse.bounds.height / 2
        }
        btnCalendarDone.layer.cornerRadius = btnCalendarDone.bounds.height / 2
        if let container = viewCalendarContainer, !container.bounds.isEmpty {
            container.layer.shadowPath = UIBezierPath(roundedRect: container.bounds, cornerRadius: 16).cgPath
        }
    }

    private func setupTraitChangeObserver() {
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: LeaveApplyController, _) in
            self.refreshDynamicBorderColors()
        }
    }

    private func refreshDynamicBorderColors() {
        viewLeave.layer.borderColor = AppColors.border.cgColor
        leaveBalanceView?.layer.borderColor = AppColors.border.cgColor
        txtFieldLeaveType.layer.borderColor = AppColors.border.cgColor
        txtViewReason.layer.borderColor = AppColors.border.cgColor
        viewLeaveType?.layer.borderColor = AppColors.border.cgColor
        viewCalendarContainer?.layer.borderColor = AppColors.border.cgColor
        applyRangeHighlights()
        updateCalendarSummaryAndFocus()
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        
        // 1. Available Balance Badge
        lblLeaveAvailable.textColor = AppColors.royalBlue
        lblLeaveAvailable.backgroundColor = UIColor(hex: "#EEF2FF")
        lblLeaveAvailable.font = AppFonts.custom(.semiBold, size: 12)
        lblLeaveAvailable.textAlignment = .center
        lblLeaveAvailable.adjustsFontSizeToFitWidth = true
        lblLeaveAvailable.minimumScaleFactor = 0.75
        lblLeaveAvailable.layer.cornerRadius = 13
        lblLeaveAvailable.clipsToBounds = true
        
        // 2. Main Card Container
        viewLeave.layer.cornerRadius = 20
        viewLeave.layer.masksToBounds = true
        viewLeave.layer.borderWidth = 1
        viewLeave.layer.borderColor = AppColors.border.cgColor
        
        leaveBalanceView?.backgroundColor = AppColors.surface
        leaveBalanceView?.layer.cornerRadius = 12
        leaveBalanceView?.layer.masksToBounds = true
        leaveBalanceView?.layer.borderWidth = 1
        leaveBalanceView?.layer.borderColor = AppColors.border.cgColor
        [lblLeaveTotalBal, lblWeekOffBal, lblHoildayBal].forEach { label in
            label?.font = AppFonts.custom(.bold, size: 15)
        }
        updateLeaveBreakdownLabels()
        
        // 3. Text Fields Styling
        styleTextField(txtFieldLeaveType)
        styleTextField(txtFieldFormDate)
        styleTextField(txtFieldToDate)
        
        txtFieldLeaveType.text = leaveTypes.first ?? "Casual Leave"
        txtFieldLeaveType.delegate = self
        txtFieldLeaveType.tintColor = .clear
        setupLeaveTypeChevron()
        updateSelectedLeaveAvailableBadge()
        
        txtFieldFormDate.placeholder = "Select date"
        txtFieldToDate.placeholder = "Select date"
        setupDateFieldsIcons()
        
        // 4. Text View Styling
        txtViewReason.layer.cornerRadius = 12
        txtViewReason.layer.borderWidth = 1
        txtViewReason.layer.borderColor = AppColors.border.cgColor
        txtViewReason.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        txtViewReason.font = AppFonts.custom(.regular, size: 14)
        
        // 5. Browse Button
        if let btnBrowse = btnBrowse {
            btnBrowse.backgroundColor = UIColor(hex: "#EEF2FF")
            btnBrowse.setTitleColor(AppColors.royalBlue, for: .normal)
            btnBrowse.titleLabel?.font = AppFonts.custom(.semiBold, size: 13)
            btnBrowse.layer.cornerRadius = 14
            btnBrowse.clipsToBounds = true
        }
        
        // 6. Submit Button
        btnSubmit.setTitle("Submit request", for: .normal)
        btnSubmit.setTitleColor(.white, for: .normal)
        btnSubmit.titleLabel?.font = AppFonts.custom(.bold, size: 16)
        btnSubmit.backgroundColor = AppColors.royalBlue
        btnSubmit.layer.cornerRadius = 26
        btnSubmit.clipsToBounds = true
    }
    
    private func styleTextField(_ textField: UITextField) {
        textField.layer.cornerRadius = 12
        textField.layer.borderWidth = 1
        textField.layer.borderColor = AppColors.border.cgColor
        textField.textColor = AppColors.textPrimary
        textField.font = AppFonts.custom(.medium, size: 14)
        
        // Left padding view
        let leftPaddingView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: textField.frame.height))
        textField.leftView = leftPaddingView
        textField.leftViewMode = .always
    }
    
    private func setupLeaveTypeChevron() {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 34, height: 24))
        container.isUserInteractionEnabled = false
        
        let chevronLabel = UILabel(frame: CGRect(x: 0, y: 0, width: 22, height: 20))
        chevronLabel.text = "⌄"
        chevronLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        chevronLabel.textColor = AppColors.textSecondary
        chevronLabel.textAlignment = .center
        
        container.addSubview(chevronLabel)
        leaveTypeChevronLabel = chevronLabel
        txtFieldLeaveType.rightView = container
        txtFieldLeaveType.rightViewMode = .always
    }
    
    private func setupLeaveTypeDropdown() {
        viewLeaveType.isHidden = true
        viewLeaveType.backgroundColor = AppColors.background
        viewLeaveType.layer.cornerRadius = 12
        viewLeaveType.layer.borderWidth = 1
        viewLeaveType.layer.borderColor = AppColors.border.cgColor
        viewLeaveType.layer.shadowColor = UIColor.black.cgColor
        viewLeaveType.layer.shadowOpacity = 0.08
        viewLeaveType.layer.shadowOffset = CGSize(width: 0, height: 4)
        viewLeaveType.layer.shadowRadius = 8
        viewLeaveType.clipsToBounds = false
        
        tblViewLeaveType.delegate = self
        tblViewLeaveType.dataSource = self
        tblViewLeaveType.layer.cornerRadius = 12
        tblViewLeaveType.clipsToBounds = true
        tblViewLeaveType.backgroundColor = .clear
        tblViewLeaveType.separatorColor = AppColors.border
        tblViewLeaveType.separatorInset = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        tblViewLeaveType.rowHeight = 40
        tblViewLeaveType.isScrollEnabled = true
        tblViewLeaveType.bounces = false
        tblViewLeaveType.showsVerticalScrollIndicator = false
        tblViewLeaveType.tableFooterView = UIView()
        
        view.bringSubviewToFront(viewLeaveType)
    }

    private func updateSelectedLeaveAvailableBadge() {
        let selectedType = txtFieldLeaveType?.text ?? leaveTypes.first ?? "Casual Leave"
        let meta = Self.balanceMetadata(for: selectedType)
        let balance = balanceText(for: selectedType)
        lblLeaveAvailable?.text = "Available \(meta.shortCode): \(balance)"
    }

    private func balanceText(for leaveType: String) -> String {
        let meta = Self.balanceMetadata(for: leaveType)
        for key in meta.cardKeys {
            if let balance = leaveBalancesByCardKey[Self.normalizedBalanceKey(key)] {
                return balance
            }
        }
        return "0"
    }

    private static func normalizedBalanceKey(_ rawValue: String) -> String {
        return rawValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
    }

    private static func balanceMetadata(for leaveType: String) -> (shortCode: String, cardKeys: [String]) {
        switch normalizedBalanceKey(leaveType) {
        case "casualleave":
            return ("CL", ["Casual leave"])
        case "earnedleave":
            return ("EL", ["Earned leave"])
        case "comoffleave", "compoffleave":
            return ("COL", ["CompOFF leave"])
        case "paternityleave":
            return ("PL", ["Paternity Leave"])
        case "maternityleave":
            return ("ML", ["Maternity leave"])
        case "restrictedleave":
            return ("RL", ["Restricted leave"])
        case "accumulate", "accumulateleave":
            return ("AL", ["Accumulate leave"])
        default:
            return ("CL", [leaveType])
        }
    }
    
    private func toggleLeaveTypeDropdown() {
        if viewLeaveType.isHidden {
            showLeaveTypeDropdown()
        } else {
            hideLeaveTypeDropdown()
        }
    }
    
    private func showLeaveTypeDropdown() {
        view.endEditing(true)
        hideCalendarDropdown()
        view.bringSubviewToFront(viewLeaveType)
        tblViewLeaveType.reloadData()
        viewLeaveType.isHidden = false
        UIView.animate(withDuration: 0.2) {
            self.leaveTypeChevronLabel?.transform = CGAffineTransform(rotationAngle: .pi)
        }
    }
    
    private func hideLeaveTypeDropdown() {
        guard viewLeaveType != nil, !viewLeaveType.isHidden else { return }
        viewLeaveType.isHidden = true
        UIView.animate(withDuration: 0.2) {
            self.leaveTypeChevronLabel?.transform = .identity
        }
    }
    
    private func setupCalendarDropdown() {
        guard let container = viewCalendarContainer,
              let leftHost = viewCalendar1,
              let rightHost = viewCalendar2 else { return }

        container.isHidden = true
        container.backgroundColor = AppColors.background
        container.layer.cornerRadius = 16
        container.layer.borderWidth = 1
        container.layer.borderColor = AppColors.border.cgColor
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOpacity = 0.12
        container.layer.shadowOffset = CGSize(width: 0, height: 6)
        container.layer.shadowRadius = 14
        container.clipsToBounds = false

        setupCalendarContainerHeader(in: container)
        setupCalendarContainerLegend(in: container)

        leftCalendarPane = buildCalendarPane(
            in: leftHost,
            side: .left,
            navAction: #selector(didTapPreviousMonthWindow)
        )
        rightCalendarPane = buildCalendarPane(
            in: rightHost,
            side: .right,
            navAction: #selector(didTapNextMonthWindow)
        )

        [leftCalendarPane, rightCalendarPane].compactMap { $0 }.forEach { pane in
            pane.calendarView.shouldSelectDate = { [weak self] date in
                guard let self = self else { return true }
                return Calendar.current.startOfDay(for: date) >= self.todayStartOfDay
            }
            pane.calendarView.onDateSelected = { [weak self] date in
                self?.handleDateTapped(date)
            }
        }

        setupRangeDragGesture()
        setDisplayedBaseMonth(currentMonthStart, animated: false)
        applyRangeHighlights()
        updateCalendarSummaryAndFocus()
        view.bringSubviewToFront(container)
    }

    private func setupCalendarContainerHeader(in container: UIView) {
        let headerBar = UIView()
        headerBar.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(headerBar)

        lblCalendarSummary.translatesAutoresizingMaskIntoConstraints = false
        lblCalendarSummary.font = AppFonts.custom(.semiBold, size: 12)
        lblCalendarSummary.textColor = AppColors.textSecondary
        lblCalendarSummary.lineBreakMode = .byTruncatingTail
        lblCalendarSummary.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        btnCalendarClear.translatesAutoresizingMaskIntoConstraints = false
        btnCalendarClear.setTitle("Clear", for: .normal)
        btnCalendarClear.setTitleColor(AppColors.textSecondary, for: .normal)
        btnCalendarClear.titleLabel?.font = AppFonts.custom(.medium, size: 12)
        btnCalendarClear.isHidden = true
        btnCalendarClear.addTarget(self, action: #selector(didTapClearDates), for: .touchUpInside)

        btnCalendarDone.translatesAutoresizingMaskIntoConstraints = false
        btnCalendarDone.setTitle("Done", for: .normal)
        btnCalendarDone.setTitleColor(AppColors.royalBlue, for: .normal)
        btnCalendarDone.titleLabel?.font = AppFonts.custom(.semiBold, size: 12)
        btnCalendarDone.backgroundColor = UIColor(hex: "#EEF2FF")
        btnCalendarDone.layer.cornerRadius = 12
        btnCalendarDone.clipsToBounds = true
        btnCalendarDone.addTarget(self, action: #selector(didTapCalendarDone), for: .touchUpInside)

        let actionStack = UIStackView(arrangedSubviews: [btnCalendarClear, btnCalendarDone])
        actionStack.translatesAutoresizingMaskIntoConstraints = false
        actionStack.axis = .horizontal
        actionStack.alignment = .center
        actionStack.spacing = 10

        headerBar.addSubview(lblCalendarSummary)
        headerBar.addSubview(actionStack)

        NSLayoutConstraint.activate([
            headerBar.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
            headerBar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            headerBar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            headerBar.heightAnchor.constraint(equalToConstant: 24),

            lblCalendarSummary.leadingAnchor.constraint(equalTo: headerBar.leadingAnchor),
            lblCalendarSummary.centerYAnchor.constraint(equalTo: headerBar.centerYAnchor),
            lblCalendarSummary.trailingAnchor.constraint(lessThanOrEqualTo: actionStack.leadingAnchor, constant: -8),

            actionStack.trailingAnchor.constraint(equalTo: headerBar.trailingAnchor),
            actionStack.centerYAnchor.constraint(equalTo: headerBar.centerYAnchor),
            btnCalendarDone.widthAnchor.constraint(greaterThanOrEqualToConstant: 54),
            btnCalendarDone.heightAnchor.constraint(equalToConstant: 24)
        ])
    }

    private func setupCalendarContainerLegend(in container: UIView) {
        let legendItems: [(code: String, title: String, dayType: EmployeeCalendarDayType)] = [
            ("H", "Holiday", .holiday),
            ("WO", "Week Off", .weekOff),
            ("RH", "Restricted", .restrictedHoliday)
        ]

        let legendStack = UIStackView()
        legendStack.translatesAutoresizingMaskIntoConstraints = false
        legendStack.axis = .horizontal
        legendStack.alignment = .center
        legendStack.spacing = 12

        for item in legendItems {
            legendStack.addArrangedSubview(
                makeLegendItem(code: item.code, title: item.title, badgeColor: item.dayType.badgeColor)
            )
        }

        container.addSubview(legendStack)

        let topAnchorTarget = stackViewCalendars?.bottomAnchor ?? container.bottomAnchor
        let topConstant: CGFloat = (stackViewCalendars != nil) ? 6 : -26

        NSLayoutConstraint.activate([
            legendStack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            legendStack.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 10),
            legendStack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -10),
            legendStack.topAnchor.constraint(equalTo: topAnchorTarget, constant: topConstant),
            legendStack.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -6),
            legendStack.heightAnchor.constraint(equalToConstant: 18)
        ])
    }

    private func makeLegendItem(code: String, title: String, badgeColor: UIColor) -> UIView {
        let badgeLabel = UILabel()
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        badgeLabel.text = code
        badgeLabel.font = UIFont.systemFont(ofSize: 7.5, weight: .bold)
        badgeLabel.textColor = .white
        badgeLabel.backgroundColor = badgeColor
        badgeLabel.textAlignment = .center
        badgeLabel.layer.cornerRadius = 6
        badgeLabel.clipsToBounds = true

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.font = AppFonts.custom(.medium, size: 10.5)
        titleLabel.textColor = AppColors.textSecondary

        let itemStack = UIStackView(arrangedSubviews: [badgeLabel, titleLabel])
        itemStack.axis = .horizontal
        itemStack.alignment = .center
        itemStack.spacing = 4

        let badgeWidth: CGFloat = code.count > 1 ? 18 : 12
        NSLayoutConstraint.activate([
            badgeLabel.widthAnchor.constraint(equalToConstant: badgeWidth),
            badgeLabel.heightAnchor.constraint(equalToConstant: 12)
        ])
        return itemStack
    }

    private func buildCalendarPane(
        in hostView: UIView,
        side: CalendarSide,
        navAction: Selector
    ) -> CalendarPane {
        hostView.subviews.forEach { $0.removeFromSuperview() }
        hostView.backgroundColor = AppColors.surface
        hostView.layer.cornerRadius = 12
        hostView.layer.borderWidth = 1
        hostView.layer.borderColor = AppColors.border.cgColor
        hostView.clipsToBounds = true

        let navButton = makeMonthNavButton(
            systemName: side == .left ? "chevron.left" : "chevron.right",
            fallbackTitle: side == .left ? "‹" : "›",
            action: navAction
        )

        let monthLabel = UILabel()
        monthLabel.translatesAutoresizingMaskIntoConstraints = false
        monthLabel.font = AppFonts.custom(.bold, size: 12.5)
        monthLabel.textColor = AppColors.textPrimary
        monthLabel.textAlignment = .center
        monthLabel.adjustsFontSizeToFitWidth = true
        monthLabel.minimumScaleFactor = 0.75

        let navContainer = UIView()
        navContainer.translatesAutoresizingMaskIntoConstraints = false
        navContainer.addSubview(navButton)
        navContainer.addSubview(monthLabel)

        let today = todayStartOfDay
        var config = CommonCalendarConfiguration.default
        config.showsHeader = false
        config.headerHeight = 0
        config.weekdayHeight = 19
        config.rowHeight = 25
        config.usesSingleLetterWeekdays = true
        config.isScrollEnabled = false
        config.minimumDate = today
        config.maximumDate = maxSelectableDate
        config.weekdayFont = AppFonts.custom(.semiBold, size: 10)
        config.titleFont = AppFonts.custom(.medium, size: 11.5)
        config.todayColor = UIColor(hex: "#EEF2FF")
        config.titleTodayColor = AppColors.royalBlue
        config.selectionColor = AppColors.royalBlue
        config.todaySelectionColor = AppColors.royalBlue
        config.titleSelectionColor = .white
        config.titleDefaultColor = AppColors.textPrimary
        config.titlePlaceholderColor = AppColors.textPlaceholder.withAlphaComponent(0.42)
        config.titleDisabledColor = AppColors.textPlaceholder.withAlphaComponent(0.42)
        config.weekdayTextColor = AppColors.textSecondary

        let calendarView = CommonCalendarView(configuration: config)
        calendarView.translatesAutoresizingMaskIntoConstraints = false

        hostView.addSubview(navContainer)
        hostView.addSubview(calendarView)

        NSLayoutConstraint.activate([
            navContainer.topAnchor.constraint(equalTo: hostView.topAnchor, constant: 6),
            navContainer.leadingAnchor.constraint(equalTo: hostView.leadingAnchor, constant: 4),
            navContainer.trailingAnchor.constraint(equalTo: hostView.trailingAnchor, constant: -4),
            navContainer.heightAnchor.constraint(equalToConstant: 24),

            navButton.centerYAnchor.constraint(equalTo: navContainer.centerYAnchor),
            navButton.widthAnchor.constraint(equalToConstant: 24),
            navButton.heightAnchor.constraint(equalToConstant: 24),
            side == .left
                ? navButton.leadingAnchor.constraint(equalTo: navContainer.leadingAnchor)
                : navButton.trailingAnchor.constraint(equalTo: navContainer.trailingAnchor),

            monthLabel.leadingAnchor.constraint(equalTo: navContainer.leadingAnchor, constant: 26),
            monthLabel.trailingAnchor.constraint(equalTo: navContainer.trailingAnchor, constant: -26),
            monthLabel.centerYAnchor.constraint(equalTo: navContainer.centerYAnchor),

            calendarView.topAnchor.constraint(equalTo: navContainer.bottomAnchor, constant: 2),
            calendarView.leadingAnchor.constraint(equalTo: hostView.leadingAnchor, constant: 4),
            calendarView.trailingAnchor.constraint(equalTo: hostView.trailingAnchor, constant: -4),
            calendarView.bottomAnchor.constraint(equalTo: hostView.bottomAnchor, constant: -4)
        ])

        return CalendarPane(
            containerView: hostView,
            monthLabel: monthLabel,
            navButton: navButton,
            calendarView: calendarView
        )
    }

    private func setupRangeDragGesture() {
        let dragHost: UIView = stackViewCalendars ?? viewCalendarContainer
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handleRangePan(_:)))
        pan.cancelsTouchesInView = true
        pan.delegate = self
        dragHost.addGestureRecognizer(pan)
        rangePanGesture = pan
    }

    private func makeMonthNavButton(systemName: String, fallbackTitle: String, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)
            button.setImage(UIImage(systemName: systemName, withConfiguration: config), for: .normal)
        } else {
            button.setTitle(fallbackTitle, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        }
        button.tintColor = AppColors.royalBlue
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func toggleCalendarDropdown(for focus: DateFieldFocus) {
        guard let container = viewCalendarContainer else { return }
        if !container.isHidden && activeDateFocus == focus {
            hideCalendarDropdown()
        } else {
            showCalendarDropdown(for: focus)
        }
    }

    private func showCalendarDropdown(for focus: DateFieldFocus) {
        guard let container = viewCalendarContainer else { return }
        view.endEditing(true)
        hideLeaveTypeDropdown()

        activeDateFocus = focus
        updateCalendarSummaryAndFocus()
        view.bringSubviewToFront(container)

        if container.isHidden {
            container.alpha = 0
            container.transform = CGAffineTransform(translationX: 0, y: -6).scaledBy(x: 0.98, y: 0.98)
            container.isHidden = false
            view.layoutIfNeeded()

            let targetBaseMonth = selectedFromDate ?? currentMonthStart
            setDisplayedBaseMonth(targetBaseMonth, animated: false)
            viewModel.fetchEmployeeCalendar(forBaseMonth: displayedBaseMonth)
            applyRangeHighlights()

            UIView.animate(withDuration: 0.22, delay: 0, options: [.curveEaseOut]) {
                container.alpha = 1
                container.transform = .identity
            }
        }
    }

    private func hideCalendarDropdown() {
        guard let container = viewCalendarContainer, !container.isHidden else {
            activeDateFocus = .none
            updateCalendarSummaryAndFocus()
            return
        }
        container.isHidden = true
        container.alpha = 1
        container.transform = .identity
        activeDateFocus = .none
        updateCalendarSummaryAndFocus()
    }

    private func setDisplayedBaseMonth(_ date: Date, animated: Bool) {
        let cal = Calendar.current
        let normalizedMonth = cal.date(from: cal.dateComponents([.year, .month], from: date)) ?? currentMonthStart
        let clampedBase: Date
        if normalizedMonth < currentMonthStart {
            clampedBase = currentMonthStart
        } else if normalizedMonth > latestBaseMonthStart {
            clampedBase = latestBaseMonthStart
        } else {
            clampedBase = normalizedMonth
        }

        displayedBaseMonth = clampedBase
        let rightMonth = cal.date(byAdding: .month, value: 1, to: clampedBase) ?? clampedBase

        leftCalendarPane?.calendarView.setCurrentPage(clampedBase, animated: animated)
        rightCalendarPane?.calendarView.setCurrentPage(rightMonth, animated: animated)

        leftCalendarPane?.monthLabel.text = compactMonthFormatter.string(from: clampedBase)
        rightCalendarPane?.monthLabel.text = compactMonthFormatter.string(from: rightMonth)

        let canGoBack = clampedBase > currentMonthStart
        leftCalendarPane?.navButton.isEnabled = canGoBack
        leftCalendarPane?.navButton.alpha = canGoBack ? 1.0 : 0.3

        let canGoForward = clampedBase < latestBaseMonthStart
        rightCalendarPane?.navButton.isEnabled = canGoForward
        rightCalendarPane?.navButton.alpha = canGoForward ? 1.0 : 0.3
    }

    private func handleDateTapped(_ date: Date) {
        let cal = Calendar.current
        let tappedDay = cal.startOfDay(for: date)
        guard tappedDay >= todayStartOfDay else { return }

        lastInteractedDate = tappedDay
        leftCalendarPane?.calendarView.clearSelection()
        rightCalendarPane?.calendarView.clearSelection()

        if let existingFrom = selectedFromDate, selectedToDate == nil {
            let fromDay = cal.startOfDay(for: existingFrom)
            if tappedDay >= fromDay {
                selectedToDate = tappedDay
            } else {
                selectedFromDate = tappedDay
                selectedToDate = nil
            }
        } else {
            selectedFromDate = tappedDay
            selectedToDate = nil
            activeDateFocus = .to
        }

        syncDateTextFields()
        if let fromDate = selectedFromDate, let toDate = selectedToDate {
            viewModel.ensureCalendarLoaded(from: fromDate, to: toDate)
        }
        applyRangeHighlights()
        updateCalendarSummaryAndFocus()
        updateLeaveBreakdownLabels()
    }

    private func updateRangeFromDrag(anchor: Date, current: Date) {
        lastInteractedDate = current
        selectedFromDate = min(anchor, current)
        selectedToDate = max(anchor, current)
        leftCalendarPane?.calendarView.clearSelection()
        rightCalendarPane?.calendarView.clearSelection()
        syncDateTextFields()
        applyRangeHighlights()
        updateCalendarSummaryAndFocus()
        updateLeaveBreakdownLabels()
    }

    private func syncDateTextFields() {
        txtFieldFormDate.text = selectedFromDate.map { dateFormatter.string(from: $0) } ?? ""
        txtFieldToDate.text = selectedToDate.map { dateFormatter.string(from: $0) } ?? ""
    }

    private func applyRangeHighlights() {
        let highlights = buildRangeHighlights()
        leftCalendarPane?.calendarView.setDateHighlights(highlights)
        rightCalendarPane?.calendarView.setDateHighlights(highlights)
    }

    private func buildRangeHighlights() -> [Date: CommonCalendarDateHighlight] {
        let cal = Calendar.current
        let today = todayStartOfDay
        var highlights: [Date: CommonCalendarDateHighlight] = [:]

        for dayInfo in viewModel.calendarDaysByKey.values {
            let day = cal.startOfDay(for: dayInfo.date)
            guard day >= today, dayInfo.dayType != .workingDay else { continue }
            highlights[day] = CommonCalendarDateHighlight(
                fillColor: dayInfo.dayType.fillColor,
                textColor: dayInfo.dayType.textColor,
                badgeText: dayInfo.dayType.badgeCode,
                badgeColor: dayInfo.dayType.badgeColor
            )
        }

        guard selectedFromDate != nil || selectedToDate != nil else {
            return highlights
        }

        let rawStart = cal.startOfDay(for: selectedFromDate ?? selectedToDate!)
        let rawEnd = cal.startOfDay(for: selectedToDate ?? selectedFromDate!)
        let rangeStart = min(rawStart, rawEnd)
        let rangeEnd = max(rawStart, rawEnd)
        let bandColor = AppColors.royalBlue.withAlphaComponent(0.15)

        if cal.isDate(rangeStart, inSameDayAs: rangeEnd) {
            let dayInfo = viewModel.calendarDayInfo(for: rangeStart)
            let isSpecialDay = (dayInfo != nil && dayInfo?.dayType != .workingDay)
            highlights[rangeStart] = CommonCalendarDateHighlight(
                fillColor: AppColors.royalBlue,
                textColor: .white,
                badgeText: isSpecialDay ? dayInfo?.dayType.badgeCode : nil,
                badgeColor: dayInfo?.dayType.badgeColor,
                rangePosition: .single
            )
            return highlights
        }

        var cursor = rangeStart
        while cursor <= rangeEnd {
            let position: CommonCalendarRangePosition
            if cal.isDate(cursor, inSameDayAs: rangeStart) {
                position = .start
            } else if cal.isDate(cursor, inSameDayAs: rangeEnd) {
                position = .end
            } else {
                position = .middle
            }

            let weekday = cal.component(.weekday, from: cursor)
            let dayOfMonth = cal.component(.day, from: cursor)
            let daysInMonth = cal.range(of: .day, in: .month, for: cursor)?.count ?? 31
            let isVisualRowStart = (weekday == 1) || (dayOfMonth == 1)
            let isVisualRowEnd = (weekday == 7) || (dayOfMonth == daysInMonth)

            let dayInfo = viewModel.calendarDayInfo(for: cursor)
            let isSpecialDay = (dayInfo != nil && dayInfo?.dayType != .workingDay)
            let isEndpoint = (position == .start || position == .end)

            let fillColor: UIColor
            let textColor: UIColor
            if isEndpoint {
                fillColor = AppColors.royalBlue
                textColor = .white
            } else if isSpecialDay, let dayInfo = dayInfo {
                fillColor = dayInfo.dayType.fillColor
                textColor = dayInfo.dayType.textColor
            } else {
                fillColor = .clear
                textColor = AppColors.royalBlue
            }

            highlights[cursor] = CommonCalendarDateHighlight(
                fillColor: fillColor,
                textColor: textColor,
                badgeText: isSpecialDay ? dayInfo?.dayType.badgeCode : nil,
                badgeColor: dayInfo?.dayType.badgeColor,
                rangePosition: position,
                rangeBandColor: bandColor,
                roundRangeLeftCap: isVisualRowStart,
                roundRangeRightCap: isVisualRowEnd
            )

            guard let nextDay = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = nextDay
        }
        return highlights
    }

    private func selectableDate(at pointInDragHost: CGPoint) -> Date? {
        let dragHost: UIView = stackViewCalendars ?? viewCalendarContainer
        if let leftCal = leftCalendarPane?.calendarView {
            let pointInLeft = dragHost.convert(pointInDragHost, to: leftCal)
            if let date = leftCal.selectableDate(at: pointInLeft) {
                return date
            }
        }
        if let rightCal = rightCalendarPane?.calendarView {
            let pointInRight = dragHost.convert(pointInDragHost, to: rightCal)
            if let date = rightCal.selectableDate(at: pointInRight) {
                return date
            }
        }
        return nil
    }

    private func updateCalendarSummaryAndFocus() {
        let hasAnyDate = (selectedFromDate != nil || selectedToDate != nil)
        btnCalendarClear.isHidden = !hasAnyDate

        if let fromDate = selectedFromDate, let toDate = selectedToDate {
            let breakdown = viewModel.calculateLeaveBreakdown(from: fromDate, to: toDate)
            let dayUnit = breakdown.leaveDays == 1 ? "day" : "days"
            let baseText: String
            if Calendar.current.isDate(fromDate, inSameDayAs: toDate) {
                baseText = "\(summaryDateFormatter.string(from: fromDate)) · \(breakdown.leaveDays) \(dayUnit)"
            } else if breakdown.weekOffDays > 0 || breakdown.holidayDays > 0 {
                baseText = "\(summaryDateFormatter.string(from: fromDate)) – \(summaryDateFormatter.string(from: toDate)) · \(breakdown.leaveDays) leave"
            } else {
                baseText = "\(summaryDateFormatter.string(from: fromDate)) – \(summaryDateFormatter.string(from: toDate)) · \(breakdown.leaveDays) \(dayUnit)"
            }
            if let eventDetail = resolvedEventDetail(for: lastInteractedDate, rangeFrom: fromDate, rangeTo: toDate) {
                lblCalendarSummary.text = "\(baseText) · \(eventDetail)"
            } else {
                lblCalendarSummary.text = baseText
            }
            lblCalendarSummary.textColor = AppColors.royalBlue
        } else if let fromDate = selectedFromDate {
            if let eventDetail = resolvedEventDetail(for: lastInteractedDate ?? fromDate, rangeFrom: fromDate, rangeTo: fromDate) {
                lblCalendarSummary.text = "From: \(summaryDateFormatter.string(from: fromDate)) · \(eventDetail)"
            } else {
                lblCalendarSummary.text = "From: \(summaryDateFormatter.string(from: fromDate)) · Select To date"
            }
            lblCalendarSummary.textColor = AppColors.royalBlue
        } else if let toDate = selectedToDate {
            if let eventDetail = resolvedEventDetail(for: lastInteractedDate ?? toDate, rangeFrom: toDate, rangeTo: toDate) {
                lblCalendarSummary.text = "To: \(summaryDateFormatter.string(from: toDate)) · \(eventDetail)"
            } else {
                lblCalendarSummary.text = "To: \(summaryDateFormatter.string(from: toDate)) · Select From date"
            }
            lblCalendarSummary.textColor = AppColors.royalBlue
        } else {
            lblCalendarSummary.text = "Tap or slide to select dates"
            lblCalendarSummary.textColor = AppColors.textSecondary
        }

        let isFromActive = (activeDateFocus == .from)
        let isToActive = (activeDateFocus == .to)

        txtFieldFormDate.layer.borderColor = (isFromActive ? AppColors.borderFocused : AppColors.border).cgColor
        txtFieldToDate.layer.borderColor = (isToActive ? AppColors.borderFocused : AppColors.border).cgColor

        let containerBorderColor = AppColors.border.cgColor
        leftCalendarPane?.containerView.layer.borderColor = containerBorderColor
        rightCalendarPane?.containerView.layer.borderColor = containerBorderColor
    }

    private func updateLeaveBreakdownLabels() {
        let breakdown = viewModel.calculateLeaveBreakdown(from: selectedFromDate, to: selectedToDate)
        lblLeaveTotalBal?.text = "\(breakdown.leaveDays)"
        lblWeekOffBal?.text = "\(breakdown.weekOffDays)"
        lblHoildayBal?.text = "\(breakdown.holidayDays)"
    }

    private func resolvedEventDetail(for tappedDate: Date?, rangeFrom: Date, rangeTo: Date) -> String? {
        if let tappedDate = tappedDate,
           let info = viewModel.calendarDayInfo(for: tappedDate),
           info.dayType != .workingDay {
            return info.eventTitle ?? info.dayTypeText
        }

        let cal = Calendar.current
        let start = min(cal.startOfDay(for: rangeFrom), cal.startOfDay(for: rangeTo))
        let end = max(cal.startOfDay(for: rangeFrom), cal.startOfDay(for: rangeTo))
        var cursor = start
        while cursor <= end {
            if let info = viewModel.calendarDayInfo(for: cursor),
               info.dayType == .holiday || info.dayType == .restrictedHoliday {
                return info.eventTitle ?? info.dayTypeText
            }
            guard let nextDay = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = nextDay
        }
        return nil
    }

    @objc private func didTapPreviousMonthWindow() {
        guard let prevMonth = Calendar.current.date(byAdding: .month, value: -1, to: displayedBaseMonth) else { return }
        setDisplayedBaseMonth(prevMonth, animated: false)
        viewModel.fetchEmployeeCalendar(forBaseMonth: displayedBaseMonth)
        applyRangeHighlights()
    }

    @objc private func didTapNextMonthWindow() {
        guard let nextMonth = Calendar.current.date(byAdding: .month, value: 1, to: displayedBaseMonth) else { return }
        setDisplayedBaseMonth(nextMonth, animated: false)
        viewModel.fetchEmployeeCalendar(forBaseMonth: displayedBaseMonth)
        applyRangeHighlights()
    }

    @objc private func handleRangePan(_ gesture: UIPanGestureRecognizer) {
        let dragHost: UIView = stackViewCalendars ?? viewCalendarContainer
        switch gesture.state {
        case .began:
            let startPoint = dragInitialTouchPoint ?? gesture.location(in: dragHost)
            guard let anchorDate = selectableDate(at: startPoint) else { return }
            let anchorDay = Calendar.current.startOfDay(for: anchorDate)
            dragAnchorDate = anchorDay
            let currentDay = selectableDate(at: gesture.location(in: dragHost))
                .map { Calendar.current.startOfDay(for: $0) } ?? anchorDay
            lastDraggedDate = currentDay
            updateRangeFromDrag(anchor: anchorDay, current: currentDay)

        case .changed:
            guard let anchorDay = dragAnchorDate,
                  let hoveredDate = selectableDate(at: gesture.location(in: dragHost)) else { return }
            let hoveredDay = Calendar.current.startOfDay(for: hoveredDate)
            if let previousHovered = lastDraggedDate,
               Calendar.current.isDate(hoveredDay, inSameDayAs: previousHovered) {
                return
            }
            lastDraggedDate = hoveredDay
            updateRangeFromDrag(anchor: anchorDay, current: hoveredDay)

        case .ended, .cancelled, .failed:
            if let fromDate = selectedFromDate, let toDate = selectedToDate {
                viewModel.ensureCalendarLoaded(from: fromDate, to: toDate)
            }
            dragAnchorDate = nil
            lastDraggedDate = nil
            dragInitialTouchPoint = nil

        default:
            break
        }
    }

    @objc private func didTapClearDates() {
        selectedFromDate = nil
        selectedToDate = nil
        lastInteractedDate = nil
        txtFieldFormDate.text = ""
        txtFieldToDate.text = ""
        leftCalendarPane?.calendarView.clearSelection()
        rightCalendarPane?.calendarView.clearSelection()
        applyRangeHighlights()
        activeDateFocus = .from
        updateCalendarSummaryAndFocus()
        updateLeaveBreakdownLabels()
    }

    @objc private func didTapCalendarDone() {
        hideCalendarDropdown()
    }

    private func setupDateFieldsIcons() {
        setupDateFieldIcon(for: txtFieldFormDate, action: #selector(didTapFromDateField))
        setupDateFieldIcon(for: txtFieldToDate, action: #selector(didTapToDateField))
        
        txtFieldFormDate.delegate = self
        txtFieldToDate.delegate = self
        txtFieldFormDate.tintColor = .clear
        txtFieldToDate.tintColor = .clear
    }
    
    private func setupDateFieldIcon(for textField: UITextField, action: Selector) {
        let button = UIButton(type: .system)
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            button.setImage(UIImage(systemName: "calendar", withConfiguration: config), for: .normal)
        } else {
            button.setTitle("📅", for: .normal)
        }
        button.tintColor = AppColors.royalBlue
        button.frame = CGRect(x: 0, y: 0, width: 34, height: 24)
        button.addTarget(self, action: action, for: .touchUpInside)
        
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 24))
        button.center = CGPoint(x: 17, y: 12)
        container.addSubview(button)
        
        textField.rightView = container
        textField.rightViewMode = .always
    }
    
    @objc private func didTapFromDateField() {
        toggleCalendarDropdown(for: .from)
    }
    
    @objc private func didTapToDateField() {
        toggleCalendarDropdown(for: .to)
    }
    
  
    
    // MARK: - Reason TextView Placeholder Handling
    
    private func setupTextView() {
        txtViewReason.delegate = self
        txtViewReason.text = placeholderReason
        txtViewReason.textColor = AppColors.textPlaceholder
    }
    
    // MARK: - Keyboard Handling
    
    private func setupTapToDismissKeyboard() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc internal override func dismissKeyboard() {
        view.endEditing(true)
        hideLeaveTypeDropdown()
        hideCalendarDropdown()
    }
    
    private func setupKeyboardObservers() {
        NotificationCenter.default.addObserver(self,selector: #selector(keyboardWillShow(_:)),name: UIResponder.keyboardWillShowNotification,object: nil)
        NotificationCenter.default.addObserver(self,selector: #selector(keyboardWillHide(_:)),name: UIResponder.keyboardWillHideNotification,object: nil)
    }
    
    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double else {return}
        
        if txtViewReason.isFirstResponder {
            let offset = min(keyboardFrame.height - 40, 150)
            UIView.animate(withDuration: duration) {
                self.view.transform = CGAffineTransform(translationX: 0, y: -offset)
            }
        }
    }
    
    @objc private func keyboardWillHide(_ notification: Notification) {
        guard let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double else {return}
        UIView.animate(withDuration: duration) {
            self.view.transform = .identity
        }
    }
    
    // MARK: - ViewModel Binding
    
    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.btnSubmit.isEnabled = !isLoading
            self.btnSubmit.alpha = isLoading ? 0.6 : 1.0
            self.btnBrowse?.isEnabled = !isLoading
            if isLoading {
                self.showLoadingHUD(message: self.viewModel.loadingMessage)
            } else {
                self.hideLoadingHUD()
            }
        }
        
        viewModel.onCalendarDaysUpdated = { [weak self] _ in
            guard let self = self else { return }
            self.applyRangeHighlights()
            self.updateCalendarSummaryAndFocus()
            self.updateLeaveBreakdownLabels()
        }

        viewModel.onLeaveBalancesUpdated = { [weak self] cards in
            self?.updateLeaveBalances(cards)
        }

        viewModel.onApplySuccess = { [weak self] message, totalLeaveDays in
            guard let self = self else { return }
            self.handleLeaveAppliedSuccess(message: message, totalLeaveDays: totalLeaveDays)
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
    
    private func handleLeaveAppliedSuccess(message: String, totalLeaveDays: Int) {
        let leaveType = txtFieldLeaveType.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let fromDate = txtFieldFormDate.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let toDate = txtFieldToDate.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let submittedReason = (txtViewReason.text == placeholderReason)
            ? ""
            : (txtViewReason.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        let submittedAttachment = selectedAttachmentFile.map { LeaveHistoryAttachment.localFile($0) }
        let appliedDateText = dateFormatter.string(from: Date())
        
        showAlert(title: "Leave Request Submitted", message: message) { [weak self] in
            guard let self = self else { return }
            
            let dayUnit = totalLeaveDays == 1 ? "day" : "days"
            let durationText: String
            if fromDate == toDate {
                durationText = "\(fromDate) · \(totalLeaveDays) \(dayUnit)"
            } else {
                durationText = "\(fromDate) – \(toDate) · \(totalLeaveDays) \(dayUnit)"
            }
            
            self.resetFormFields()
            
            // If embedded inside LeaveBalanceController, push to history & switch to History tab (index 2)
            if let balanceParent = self.parent as? LeaveBalanceController {
                balanceParent.addNewLeaveToHistory(
                    leaveType: leaveType,
                    durationText: durationText,
                    appliedDateText: appliedDateText,
                    reason: submittedReason,
                    attachment: submittedAttachment
                )
                balanceParent.switchToTab(index: 2)
            } else if let nav = self.navigationController, nav.viewControllers.first != self {
                nav.popViewController(animated: true)
            }
        }
    }
    
    private func resetFormFields() {
        selectedFromDate = nil
        selectedToDate = nil
        lastInteractedDate = nil
        selectedAttachmentFile = nil
        txtFieldFormDate.text = ""
        txtFieldToDate.text = ""
        leftCalendarPane?.calendarView.clearSelection()
        rightCalendarPane?.calendarView.clearSelection()
        setDisplayedBaseMonth(currentMonthStart, animated: false)
        applyRangeHighlights()
        updateLeaveBreakdownLabels()
        hideCalendarDropdown()
        txtViewReason.text = placeholderReason
        txtViewReason.textColor = AppColors.textPlaceholder
        lblAttachmentName?.text = "Upload PDF, JPG or PNG"
        lblAttachmentName?.textColor = AppColors.textSecondary
    }
    
    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else { return }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }
    
    // MARK: - Actions
    
    @IBAction func btnBrowseTapped(_ sender: Any) {
        hideLeaveTypeDropdown()
        hideCalendarDropdown()
        let documentPicker: UIDocumentPickerViewController
        if #available(iOS 14.0, *) {
            let supportedTypes: [UTType] = [.pdf, .png, .jpeg, .image]
            documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: supportedTypes, asCopy: true)
        } else {
            documentPicker = UIDocumentPickerViewController(documentTypes: ["public.image", "com.adobe.pdf"], in: .import)
        }
        documentPicker.delegate = self
        documentPicker.allowsMultipleSelection = false
        present(documentPicker, animated: true)
    }
    
    @IBAction func btnSubmitLeave(_ sender: Any) {
        view.endEditing(true)
        hideLeaveTypeDropdown()
        hideCalendarDropdown()
        
        let leaveType = txtFieldLeaveType.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let reason = (txtViewReason.text == placeholderReason)
            ? ""
            : (txtViewReason.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        
        viewModel.applyLeave(
            leaveType: leaveType,
            startDate: selectedFromDate,
            endDate: selectedToDate,
            reason: reason,
            remark: "",
            file: selectedAttachmentFile
        )
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension LeaveApplyController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return leaveTypes.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "LeaveTypeTableViewCell",for: indexPath) as? LeaveTypeTableViewCell else {return UITableViewCell()}
        
        let leaveType = leaveTypes[indexPath.row]
        let balance = balanceText(for: leaveType)
        let isSelected = (leaveType == txtFieldLeaveType.text)
        cell.configure(title: leaveType, balance: balance, isSelected: isSelected)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        txtFieldLeaveType.text = leaveTypes[indexPath.row]
        updateSelectedLeaveAvailableBadge()
        hideLeaveTypeDropdown()
    }
}

// MARK: - UITextViewDelegate

extension LeaveApplyController: UITextViewDelegate {
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        hideLeaveTypeDropdown()
        hideCalendarDropdown()
        if textView.text == placeholderReason {
            textView.text = ""
            textView.textColor = AppColors.textPrimary
        }

    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            textView.text = placeholderReason
            textView.textColor = AppColors.textPlaceholder
        }
    }

}

// MARK: - UIDocumentPickerDelegate

extension LeaveApplyController: UIDocumentPickerDelegate {
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let selectedUrl = urls.first else { return }

        MultipartFormFile.loadAsync(from: selectedUrl) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let file):
                self.selectedAttachmentFile = file
                self.lblAttachmentName?.text = file.fileName
                self.lblAttachmentName?.textColor = AppColors.royalBlue

            case .failure(let error):
                self.selectedAttachmentFile = nil
                self.lblAttachmentName?.text = "Upload PDF, JPG or PNG"
                self.lblAttachmentName?.textColor = AppColors.textSecondary
                self.showAlert(title: "Attachment Error", message: error.localizedDescription)
            }
        }
    }
    
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        // User cancelled, keep existing attachment or text
    }
}

// MARK: - UITextFieldDelegate

extension LeaveApplyController: UITextFieldDelegate {
    
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        if textField == txtFieldLeaveType {
            hideCalendarDropdown()
            toggleLeaveTypeDropdown()
            return false
        } else if textField == txtFieldFormDate {
            hideLeaveTypeDropdown()
            toggleCalendarDropdown(for: .from)
            return false
        } else if textField == txtFieldToDate {
            hideLeaveTypeDropdown()
            toggleCalendarDropdown(for: .to)
            return false
        }
        return true
    }
}

// MARK: - UIGestureRecognizerDelegate

extension LeaveApplyController: UIGestureRecognizerDelegate {
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if gestureRecognizer === rangePanGesture {
            let dragHost: UIView = stackViewCalendars ?? viewCalendarContainer
            dragInitialTouchPoint = touch.location(in: dragHost)
            return true
        }

        guard let touchedView = touch.view else { return true }
        let interactiveViews: [UIView?] = [
            viewLeaveType,
            txtFieldLeaveType,
            viewCalendarContainer,
            txtFieldFormDate,
            txtFieldToDate
        ]
        for targetView in interactiveViews.compactMap({ $0 }) {
            if touchedView.isDescendant(of: targetView) {
                return false
            }
        }
        return true
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer === rangePanGesture {
            guard let startPoint = dragInitialTouchPoint else { return false }
            return selectableDate(at: startPoint) != nil
        }
        return true
    }
}
