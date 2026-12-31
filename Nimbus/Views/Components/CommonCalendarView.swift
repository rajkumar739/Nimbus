//
//  CommonCalendarView.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 30/11/26.
//

import UIKit
import FSCalendar

// MARK: - Calendar Configuration

public struct CommonCalendarConfiguration {
    public var scrollDirection: FSCalendarScrollDirection
    public var scope: FSCalendarScope
    public var showsHeader: Bool
    public var headerHeight: CGFloat
    public var weekdayHeight: CGFloat
    public var rowHeight: CGFloat
    public var firstWeekday: UInt
    public var allowsMultipleSelection: Bool
    public var usesSingleLetterWeekdays: Bool
    public var isScrollEnabled: Bool
    
    // Colors
    public var selectionColor: UIColor
    public var todayColor: UIColor
    public var todaySelectionColor: UIColor
    public var titleDefaultColor: UIColor
    public var titleSelectionColor: UIColor
    public var titleTodayColor: UIColor
    public var titlePlaceholderColor: UIColor
    public var titleDisabledColor: UIColor?
    public var weekdayTextColor: UIColor
    public var headerTitleColor: UIColor
    public var eventDefaultColor: UIColor
    public var borderRadius: CGFloat
    
    // Fonts
    public var titleFont: UIFont
    public var weekdayFont: UIFont
    public var headerFont: UIFont
    
    // Date bounds
    public var minimumDate: Date?
    public var maximumDate: Date?
    
    public init(
        scrollDirection: FSCalendarScrollDirection = .horizontal,
        scope: FSCalendarScope = .month,
        showsHeader: Bool = false,
        headerHeight: CGFloat = 0,
        weekdayHeight: CGFloat = 26,
        rowHeight: CGFloat = 36,
        firstWeekday: UInt = 1,
        allowsMultipleSelection: Bool = false,
        usesSingleLetterWeekdays: Bool = false,
        isScrollEnabled: Bool = true,
        selectionColor: UIColor = AppColors.royalBlue,
        todayColor: UIColor = UIColor(hex: "#EEF2FF"),
        todaySelectionColor: UIColor = AppColors.royalBlue,
        titleDefaultColor: UIColor = AppColors.textPrimary,
        titleSelectionColor: UIColor = .white,
        titleTodayColor: UIColor = AppColors.royalBlue,
        titlePlaceholderColor: UIColor = AppColors.textSecondary.withAlphaComponent(0.35),
        titleDisabledColor: UIColor? = nil,
        weekdayTextColor: UIColor = AppColors.textSecondary,
        headerTitleColor: UIColor = AppColors.textPrimary,
        eventDefaultColor: UIColor = AppColors.royalBlue,
        borderRadius: CGFloat = 1.0,
        titleFont: UIFont = AppFonts.custom(.medium, size: 14),
        weekdayFont: UIFont = AppFonts.custom(.semiBold, size: 12),
        headerFont: UIFont = AppFonts.custom(.bold, size: 16),
        minimumDate: Date? = nil,
        maximumDate: Date? = nil
    ) {
        self.scrollDirection = scrollDirection
        self.scope = scope
        self.showsHeader = showsHeader
        self.headerHeight = showsHeader ? (headerHeight > 0 ? headerHeight : 40) : 0
        self.weekdayHeight = weekdayHeight
        self.rowHeight = rowHeight
        self.firstWeekday = firstWeekday
        self.allowsMultipleSelection = allowsMultipleSelection
        self.usesSingleLetterWeekdays = usesSingleLetterWeekdays
        self.isScrollEnabled = isScrollEnabled
        self.selectionColor = selectionColor
        self.todayColor = todayColor
        self.todaySelectionColor = todaySelectionColor
        self.titleDefaultColor = titleDefaultColor
        self.titleSelectionColor = titleSelectionColor
        self.titleTodayColor = titleTodayColor
        self.titlePlaceholderColor = titlePlaceholderColor
        self.titleDisabledColor = titleDisabledColor
        self.weekdayTextColor = weekdayTextColor
        self.headerTitleColor = headerTitleColor
        self.eventDefaultColor = eventDefaultColor
        self.borderRadius = borderRadius
        self.titleFont = titleFont
        self.weekdayFont = weekdayFont
        self.headerFont = headerFont
        self.minimumDate = minimumDate
        self.maximumDate = maximumDate
    }
    
    /// Default standard configuration for app-wide use
    public static var `default`: CommonCalendarConfiguration {
        return CommonCalendarConfiguration()
    }
    
    /// Configuration with built-in header visible
    public static var withHeader: CommonCalendarConfiguration {
        var config = CommonCalendarConfiguration()
        config.showsHeader = true
        config.headerHeight = 40
        return config
    }
}

// MARK: - Date Highlight Model

public enum CommonCalendarRangePosition: Equatable {
    case single
    case start
    case middle
    case end
}

public struct CommonCalendarDateHighlight: Equatable {
    public let fillColor: UIColor
    public let textColor: UIColor
    public let badgeText: String?
    public let badgeColor: UIColor
    public let rangePosition: CommonCalendarRangePosition?
    public let rangeBandColor: UIColor?
    public let roundRangeLeftCap: Bool
    public let roundRangeRightCap: Bool

    public init(
        fillColor: UIColor,
        textColor: UIColor,
        badgeText: String? = nil,
        badgeColor: UIColor? = nil,
        rangePosition: CommonCalendarRangePosition? = nil,
        rangeBandColor: UIColor? = nil,
        roundRangeLeftCap: Bool = false,
        roundRangeRightCap: Bool = false
    ) {
        self.fillColor = fillColor
        self.textColor = textColor
        self.badgeText = badgeText
        self.badgeColor = badgeColor ?? textColor
        self.rangePosition = rangePosition
        self.rangeBandColor = rangeBandColor
        self.roundRangeLeftCap = roundRangeLeftCap
        self.roundRangeRightCap = roundRangeRightCap
    }
}

// MARK: - Delegate Protocol

public protocol CommonCalendarViewDelegate: AnyObject {
    func calendarView(_ calendarView: CommonCalendarView, didSelect date: Date)
    func calendarView(_ calendarView: CommonCalendarView, didDeselect date: Date)
    func calendarView(_ calendarView: CommonCalendarView, didChangeMonthTo date: Date, monthTitle: String)
    func calendarView(_ calendarView: CommonCalendarView, eventColorsFor date: Date) -> [UIColor]?
    func calendarView(_ calendarView: CommonCalendarView, shouldSelect date: Date) -> Bool
}

public extension CommonCalendarViewDelegate {
    func calendarView(_ calendarView: CommonCalendarView, didDeselect date: Date) {}
    func calendarView(_ calendarView: CommonCalendarView, didChangeMonthTo date: Date, monthTitle: String) {}
    func calendarView(_ calendarView: CommonCalendarView, eventColorsFor date: Date) -> [UIColor]? { return nil }
    func calendarView(_ calendarView: CommonCalendarView, shouldSelect date: Date) -> Bool { return true }
}

// MARK: - CommonCalendarView Component

open class CommonCalendarView: UIView {
    
    // MARK: - Public Properties
    
    public weak var delegate: CommonCalendarViewDelegate?
    
    /// Callback closures
    public var onDateSelected: ((Date) -> Void)?
    public var onDateDeselected: ((Date) -> Void)?
    public var onMonthChanged: ((Date, String) -> Void)?
    public var shouldSelectDate: ((Date) -> Bool)?
    public var eventColorsProvider: ((Date) -> [UIColor]?)?
    
    public private(set) var calendar: FSCalendar!
    
    public var configuration: CommonCalendarConfiguration = .default {
        didSet {
            applyConfiguration()
        }
    }
    
    public var selectedDate: Date? {
        return calendar.selectedDate
    }
    
    public var selectedDates: [Date] {
        return calendar.selectedDates
    }
    
    public var currentPage: Date {
        get { return calendar.currentPage }
        set { calendar.setCurrentPage(newValue, animated: true) }
    }
    
    public var currentMonthTitle: String {
        return monthFormatter.string(from: calendar.currentPage)
    }
    
    public var allowsMultipleSelection: Bool {
        get { return calendar.allowsMultipleSelection }
        set { calendar.allowsMultipleSelection = newValue }
    }
    
    // MARK: - Private Properties
    
    private var eventsDictionary: [String: [UIColor]] = [:]
    private var dateHighlightsDictionary: [String: CommonCalendarDateHighlight] = [:]
    
    private lazy var monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter
    }()
    
    private lazy var dayKeyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone.current
        return formatter
    }()
    
    // MARK: - Initialization
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }
    
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    public convenience init(configuration: CommonCalendarConfiguration) {
        self.init(frame: .zero)
        self.configuration = configuration
        applyConfiguration()
    }
    
    // MARK: - Setup
    
    private func setupView() {
        backgroundColor = .clear
        
        calendar = FSCalendar(frame: bounds)
        calendar.translatesAutoresizingMaskIntoConstraints = false
        calendar.register(CommonCalendarDayCell.self, forCellReuseIdentifier: CommonCalendarDayCell.reuseIdentifier)
        calendar.dataSource = self
        calendar.delegate = self
        addSubview(calendar)
        
        NSLayoutConstraint.activate([
            calendar.topAnchor.constraint(equalTo: topAnchor),
            calendar.leadingAnchor.constraint(equalTo: leadingAnchor),
            calendar.trailingAnchor.constraint(equalTo: trailingAnchor),
            calendar.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        
        applyConfiguration()
    }
    
    private func applyConfiguration() {
        guard calendar != nil else { return }
        
        calendar.scrollDirection = configuration.scrollDirection
        calendar.scrollEnabled = configuration.isScrollEnabled
        calendar.scope = configuration.scope
        calendar.allowsMultipleSelection = configuration.allowsMultipleSelection
        calendar.firstWeekday = configuration.firstWeekday
        calendar.headerHeight = configuration.headerHeight
        calendar.weekdayHeight = configuration.weekdayHeight
        calendar.rowHeight = configuration.rowHeight
        calendar.placeholderType = .none
        
        // Appearance styling
        let appearance = calendar.appearance
        appearance.headerTitleFont = configuration.headerFont
        appearance.headerTitleColor = configuration.headerTitleColor
        appearance.headerDateFormat = "MMMM yyyy"
        appearance.headerMinimumDissolvedAlpha = 0.0
        
        appearance.weekdayFont = configuration.weekdayFont
        appearance.weekdayTextColor = configuration.weekdayTextColor
        appearance.caseOptions = configuration.usesSingleLetterWeekdays ? .weekdayUsesSingleUpperCase : []
        
        appearance.titleFont = configuration.titleFont
        appearance.titleDefaultColor = configuration.titleDefaultColor
        appearance.titleSelectionColor = configuration.titleSelectionColor
        appearance.titleTodayColor = configuration.titleTodayColor
        appearance.titlePlaceholderColor = configuration.titlePlaceholderColor
        
        appearance.selectionColor = configuration.selectionColor
        appearance.todayColor = configuration.todayColor
        appearance.todaySelectionColor = configuration.todaySelectionColor
        appearance.borderRadius = configuration.borderRadius
        
        appearance.eventDefaultColor = configuration.eventDefaultColor
        appearance.eventSelectionColor = configuration.eventDefaultColor
        appearance.eventOffset = CGPoint(x: 0, y: -2)
        
        calendar.reloadData()
    }
    
    // MARK: - Public Event Helpers
    
    /// Set event dots with specific colors for dates
    public func setEvents(_ events: [Date: [UIColor]]) {
        eventsDictionary.removeAll()
        for (date, colors) in events {
            let key = dayKeyFormatter.string(from: date)
            eventsDictionary[key] = colors
        }
        calendar.reloadData()
    }
    
    /// Add an event dot for a specific date
    public func addEvent(on date: Date, color: UIColor) {
        let key = dayKeyFormatter.string(from: date)
        var existing = eventsDictionary[key] ?? []
        existing.append(color)
        eventsDictionary[key] = existing
        calendar.reloadData()
    }
    
    /// Clear all registered event dots
    public func clearEvents() {
        eventsDictionary.removeAll()
        calendar.reloadData()
    }

    /// Set circular date highlights, range bands, and optional top-right badges (e.g. P, A, L)
    public func setDateHighlights(_ highlights: [Date: CommonCalendarDateHighlight]) {
        dateHighlightsDictionary.removeAll()
        for (date, highlight) in highlights {
            let key = dayKeyFormatter.string(from: date)
            dateHighlightsDictionary[key] = highlight
        }
        UIView.performWithoutAnimation {
            calendar.reloadData()
        }
    }

    /// Clear all circular date highlights
    public func clearDateHighlights() {
        dateHighlightsDictionary.removeAll()
        calendar.reloadData()
    }

    private func dateHighlight(for date: Date) -> CommonCalendarDateHighlight? {
        let key = dayKeyFormatter.string(from: date)
        return dateHighlightsDictionary[key]
    }

    private func applyHighlight(to cell: CommonCalendarDayCell, for date: Date, monthPosition: FSCalendarMonthPosition) {
        guard monthPosition == .current else {
            cell.apply(highlight: nil)
            return
        }
        cell.apply(highlight: dateHighlight(for: date))
    }
    
    // MARK: - Public Navigation Helpers
    
    /// Advance to the next month
    public func goToNextMonth(animated: Bool = true) {
        let cal = Calendar.current
        if let nextMonth = cal.date(byAdding: .month, value: 1, to: calendar.currentPage) {
            calendar.setCurrentPage(nextMonth, animated: animated)
            notifyMonthChange(date: calendar.currentPage)
        }
    }
    
    /// Retreat to the previous month
    public func goToPreviousMonth(animated: Bool = true) {
        let cal = Calendar.current
        if let prevMonth = cal.date(byAdding: .month, value: -1, to: calendar.currentPage) {
            calendar.setCurrentPage(prevMonth, animated: animated)
            notifyMonthChange(date: calendar.currentPage)
        }
    }
    
    /// Jump directly to today's date
    public func goToToday(animated: Bool = true) {
        let today = Date()
        calendar.setCurrentPage(today, animated: animated)
        calendar.select(today)
        notifyMonthChange(date: today)
        delegate?.calendarView(self, didSelect: today)
        onDateSelected?(today)
    }
    
    /// Set the displayed month page programmatically and notify observers
    public func setCurrentPage(_ date: Date, animated: Bool = false) {
        calendar.setCurrentPage(date, animated: animated)
        notifyMonthChange(date: calendar.currentPage)
    }

    /// Select a specific date programmatically
    public func selectDate(_ date: Date, scrollToDate: Bool = false) {
        calendar.select(date, scrollToDate: scrollToDate)
    }
    
    /// Deselect a specific date programmatically
    public func deselectDate(_ date: Date) {
        calendar.deselect(date)
    }

    /// Deselect all currently selected dates
    public func clearSelection() {
        for date in calendar.selectedDates {
            calendar.deselect(date)
        }
    }

    /// Returns the selectable current-month date at a point in this view's coordinate space
    public func selectableDate(at point: CGPoint) -> Date? {
        guard bounds.contains(point) else { return nil }
        for cell in calendar.visibleCells() {
            guard !cell.isHidden,
                  calendar.monthPosition(for: cell) == .current else { continue }
            let cellFrame = cell.convert(cell.bounds, to: self)
            guard cellFrame.contains(point),
                  let date = calendar.date(for: cell),
                  isDateSelectable(date) else { continue }
            return date
        }
        return nil
    }

    private func isDateSelectable(_ date: Date) -> Bool {
        let cal = Calendar.current
        let day = cal.startOfDay(for: date)
        if let minDate = configuration.minimumDate, day < cal.startOfDay(for: minDate) {
            return false
        }
        if let maxDate = configuration.maximumDate, day > cal.startOfDay(for: maxDate) {
            return false
        }
        if let shouldSelectDate = shouldSelectDate, !shouldSelectDate(date) {
            return false
        }
        return delegate?.calendarView(self, shouldSelect: date) ?? true
    }
    
    /// Force reload of calendar data and appearances
    public func reloadData() {
        calendar.reloadData()
    }
    
    private func notifyMonthChange(date: Date) {
        let title = monthFormatter.string(from: date)
        delegate?.calendarView(self, didChangeMonthTo: date, monthTitle: title)
        onMonthChanged?(date, title)
    }
}

// MARK: - FSCalendarDataSource

extension CommonCalendarView: FSCalendarDataSource {

    public func calendar(_ calendar: FSCalendar, cellFor date: Date, at position: FSCalendarMonthPosition) -> FSCalendarCell {
        guard let cell = calendar.dequeueReusableCell(
            withIdentifier: CommonCalendarDayCell.reuseIdentifier,
            for: date,
            at: position
        ) as? CommonCalendarDayCell else {
            return FSCalendarCell()
        }
        applyHighlight(to: cell, for: date, monthPosition: position)
        return cell
    }
    
    public func calendar(_ calendar: FSCalendar, numberOfEventsFor date: Date) -> Int {
        if let provider = eventColorsProvider, let colors = provider(date) {
            return colors.count
        }
        let key = dayKeyFormatter.string(from: date)
        if let colors = eventsDictionary[key] {
            return colors.count
        }
        if let delegateColors = delegate?.calendarView(self, eventColorsFor: date) {
            return delegateColors.count
        }
        return 0
    }
    
    public func minimumDate(for calendar: FSCalendar) -> Date {
        return configuration.minimumDate ?? Calendar.current.date(byAdding: .year, value: -2, to: Date()) ?? Date()
    }
    
    public func maximumDate(for calendar: FSCalendar) -> Date {
        return configuration.maximumDate ?? Calendar.current.date(byAdding: .year, value: 2, to: Date()) ?? Date()
    }
}

// MARK: - FSCalendarDelegate

extension CommonCalendarView: FSCalendarDelegate {
    
    public func calendar(_ calendar: FSCalendar, shouldSelect date: Date, at monthPosition: FSCalendarMonthPosition) -> Bool {
        guard monthPosition == .current else { return false }
        return isDateSelectable(date)
    }
    
    public func calendar(_ calendar: FSCalendar, didSelect date: Date, at monthPosition: FSCalendarMonthPosition) {
        delegate?.calendarView(self, didSelect: date)
        onDateSelected?(date)
    }
    
    public func calendar(_ calendar: FSCalendar, didDeselect date: Date, at monthPosition: FSCalendarMonthPosition) {
        delegate?.calendarView(self, didDeselect: date)
        onDateDeselected?(date)
    }
    
    public func calendar(_ calendar: FSCalendar, willDisplay cell: FSCalendarCell, for date: Date, at monthPosition: FSCalendarMonthPosition) {
        if let dayCell = cell as? CommonCalendarDayCell {
            applyHighlight(to: dayCell, for: date, monthPosition: monthPosition)
        }
    }

    public func calendarCurrentPageDidChange(_ calendar: FSCalendar) {
        notifyMonthChange(date: calendar.currentPage)
    }
}

// MARK: - FSCalendarDelegateAppearance

extension CommonCalendarView: FSCalendarDelegateAppearance {

    public func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, fillDefaultColorFor date: Date) -> UIColor? {
        if let highlightColor = dateHighlight(for: date)?.fillColor {
            return highlightColor
        }
        if !isDateSelectable(date) {
            return .clear
        }
        return nil
    }

    public func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, fillSelectionColorFor date: Date) -> UIColor? {
        return dateHighlight(for: date)?.fillColor
    }

    public func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, titleDefaultColorFor date: Date) -> UIColor? {
        if let highlightColor = dateHighlight(for: date)?.textColor {
            return highlightColor
        }
        if !isDateSelectable(date) {
            return configuration.titleDisabledColor ?? configuration.titlePlaceholderColor
        }
        return nil
    }

    public func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, titleSelectionColorFor date: Date) -> UIColor? {
        return dateHighlight(for: date)?.textColor
    }

    public func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, borderSelectionColorFor date: Date) -> UIColor? {
        guard let highlight = dateHighlight(for: date), highlight.rangePosition == nil else { return nil }
        return configuration.selectionColor
    }
    
    public func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, eventDefaultColorsFor date: Date) -> [UIColor]? {
        if let provider = eventColorsProvider, let colors = provider(date) {
            return colors
        }
        let key = dayKeyFormatter.string(from: date)
        if let colors = eventsDictionary[key] {
            return colors
        }
        if let delegateColors = delegate?.calendarView(self, eventColorsFor: date) {
            return delegateColors
        }
        return nil
    }
    
    public func calendar(_ calendar: FSCalendar, appearance: FSCalendarAppearance, eventSelectionColorsFor date: Date) -> [UIColor]? {
        return self.calendar(calendar, appearance: appearance, eventDefaultColorsFor: date)
    }
}

// MARK: - Modal Calendar Picker Controller

public class CommonCalendarPickerController: UIViewController {
    
    // MARK: - Properties
    
    public var onDateSelected: ((Date) -> Void)?
    public var onCancel: (() -> Void)?
    
    private var pickerTitle: String
    private var initialDate: Date?
    private var minDate: Date?
    private var maxDate: Date?
    
    private let containerView = UIView()
    private let headerLabel = UILabel()
    private let monthLabel = UILabel()
    private let prevMonthButton = UIButton(type: .system)
    private let nextMonthButton = UIButton(type: .system)
    private var calendarView: CommonCalendarView!
    private let confirmButton = UIButton(type: .system)
    private let cancelButton = UIButton(type: .system)
    
    private var selectedDate: Date?
    
    // MARK: - Initialization
    
    public init(
        title: String = "Select Date",
        initialDate: Date? = nil,
        minDate: Date? = nil,
        maxDate: Date? = nil
    ) {
        self.pickerTitle = title
        self.initialDate = initialDate
        self.minDate = minDate
        self.maxDate = maxDate
        self.selectedDate = initialDate ?? Date()
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }
    
    required init?(coder: NSCoder) {
        self.pickerTitle = "Select Date"
        super.init(coder: coder)
    }
    
    // MARK: - Lifecycle
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let initial = selectedDate {
            calendarView.selectDate(initial, scrollToDate: true)
            calendarView.currentPage = initial
            updateMonthLabel()
        }
    }
    
    // MARK: - Presentation Helper
    
    public static func present(
        from presenter: UIViewController,
        title: String = "Select Date",
        initialDate: Date? = nil,
        minDate: Date? = nil,
        maxDate: Date? = nil,
        completion: @escaping (Date) -> Void
    ) {
        let picker = CommonCalendarPickerController(
            title: title,
            initialDate: initialDate,
            minDate: minDate,
            maxDate: maxDate
        )
        picker.onDateSelected = completion
        presenter.present(picker, animated: true)
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        
        let tapDismiss = UITapGestureRecognizer(target: self, action: #selector(handleBackgroundTap(_:)))
        tapDismiss.cancelsTouchesInView = false
        view.addGestureRecognizer(tapDismiss)
        
        // Container Card
        containerView.backgroundColor = AppColors.surface
        containerView.layer.cornerRadius = 24
        containerView.layer.masksToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(containerView)
        
        // Title Label
        headerLabel.text = pickerTitle
        headerLabel.font = AppFonts.custom(.bold, size: 18)
        headerLabel.textColor = AppColors.textPrimary
        headerLabel.textAlignment = .center
        headerLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(headerLabel)
        
        // Month Navigation Stack
        let monthStack = UIStackView()
        monthStack.axis = .horizontal
        monthStack.alignment = .center
        monthStack.distribution = .equalCentering
        monthStack.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(monthStack)
        
        prevMonthButton.setTitle("‹", for: .normal)
        prevMonthButton.titleLabel?.font = UIFont.systemFont(ofSize: 28, weight: .semibold)
        prevMonthButton.tintColor = AppColors.royalBlue
        prevMonthButton.addTarget(self, action: #selector(didTapPrevMonth), for: .touchUpInside)
        
        nextMonthButton.setTitle("›", for: .normal)
        nextMonthButton.titleLabel?.font = UIFont.systemFont(ofSize: 28, weight: .semibold)
        nextMonthButton.tintColor = AppColors.royalBlue
        nextMonthButton.addTarget(self, action: #selector(didTapNextMonth), for: .touchUpInside)
        
        monthLabel.font = AppFonts.custom(.semiBold, size: 16)
        monthLabel.textColor = AppColors.textPrimary
        monthLabel.textAlignment = .center
        
        monthStack.addArrangedSubview(prevMonthButton)
        monthStack.addArrangedSubview(monthLabel)
        monthStack.addArrangedSubview(nextMonthButton)
        
        // Calendar Setup
        var config = CommonCalendarConfiguration.default
        config.showsHeader = false
        config.headerHeight = 0
        config.minimumDate = minDate
        config.maximumDate = maxDate
        
        calendarView = CommonCalendarView(configuration: config)
        calendarView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(calendarView)
        
        calendarView.onDateSelected = { [weak self] date in
            self?.selectedDate = date
        }
        
        calendarView.onMonthChanged = { [weak self] _, title in
            self?.monthLabel.text = title
        }
        
        // Button Stack
        let buttonStack = UIStackView()
        buttonStack.axis = .horizontal
        buttonStack.spacing = 12
        buttonStack.distribution = .fillEqually
        buttonStack.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(buttonStack)
        
        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.setTitleColor(AppColors.textSecondary, for: .normal)
        cancelButton.titleLabel?.font = AppFonts.custom(.medium, size: 15)
        cancelButton.backgroundColor = AppColors.surfaceSecondary
        cancelButton.layer.cornerRadius = 14
        cancelButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        cancelButton.addTarget(self, action: #selector(didTapCancel), for: .touchUpInside)
        
        confirmButton.setTitle("Select", for: .normal)
        confirmButton.setTitleColor(.white, for: .normal)
        confirmButton.titleLabel?.font = AppFonts.custom(.bold, size: 15)
        confirmButton.backgroundColor = AppColors.royalBlue
        confirmButton.layer.cornerRadius = 14
        confirmButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        confirmButton.addTarget(self, action: #selector(didTapConfirm), for: .touchUpInside)
        
        buttonStack.addArrangedSubview(cancelButton)
        buttonStack.addArrangedSubview(confirmButton)
        
        // Layout Constraints
        NSLayoutConstraint.activate([
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            containerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            
            headerLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 20),
            headerLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 20),
            headerLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20),
            
            monthStack.topAnchor.constraint(equalTo: headerLabel.bottomAnchor, constant: 14),
            monthStack.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            monthStack.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
            prevMonthButton.widthAnchor.constraint(equalToConstant: 40),
            nextMonthButton.widthAnchor.constraint(equalToConstant: 40),
            
            calendarView.topAnchor.constraint(equalTo: monthStack.bottomAnchor, constant: 10),
            calendarView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            calendarView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            calendarView.heightAnchor.constraint(equalToConstant: 260),
            
            buttonStack.topAnchor.constraint(equalTo: calendarView.bottomAnchor, constant: 16),
            buttonStack.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 20),
            buttonStack.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20),
            buttonStack.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -20)
        ])
        
        updateMonthLabel()
    }
    
    private func updateMonthLabel() {
        monthLabel.text = calendarView.currentMonthTitle
    }
    
    // MARK: - Actions
    
    @objc private func handleBackgroundTap(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: view)
        if !containerView.frame.contains(location) {
            didTapCancel()
        }
    }
    
    @objc private func didTapPrevMonth() {
        calendarView.goToPreviousMonth()
        updateMonthLabel()
    }
    
    @objc private func didTapNextMonth() {
        calendarView.goToNextMonth()
        updateMonthLabel()
    }
    
    @objc private func didTapCancel() {
        dismiss(animated: true) { [weak self] in
            self?.onCancel?()
        }
    }
    
    @objc private func didTapConfirm() {
        guard let selected = selectedDate else { return }
        dismiss(animated: true) { [weak self] in
            self?.onDateSelected?(selected)
        }
    }
}

// MARK: - Custom Calendar Day Cell

private final class CommonCalendarDayCell: FSCalendarCell {
    static let reuseIdentifier = "CommonCalendarDayCell"

    private let badgeView: UIView = {
        let view = UIView()
        view.clipsToBounds = true
        view.isHidden = true
        return view
    }()

    private let badgeLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 8.5, weight: .bold)
        label.textColor = .white
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        return label
    }()

    private let rangeBandLayer: CALayer = {
        let layer = CALayer()
        layer.isHidden = true
        return layer
    }()

    private var hasCustomHighlight: Bool = false
    private var currentHighlight: CommonCalendarDateHighlight?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupBadge()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setupBadge()
    }

    private func setupBadge() {
        contentView.layer.insertSublayer(rangeBandLayer, below: shapeLayer)
        badgeView.addSubview(badgeLabel)
        contentView.addSubview(badgeView)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        contentView.bringSubviewToFront(badgeView)

        layoutRangeBand()

        let circleFrame = shapeLayer.frame
        let badgeHeight = min(14, max(10.5, circleFrame.height * 0.5))
        let badgeTextCount = badgeLabel.text?.count ?? 1
        let badgeWidth = badgeTextCount > 1 ? badgeHeight * 1.38 : badgeHeight
        let badgeOriginX = min(max(0, contentView.bounds.maxX - badgeWidth), circleFrame.maxX - badgeHeight * 0.52)
        let badgeOriginY = max(0, circleFrame.minY - badgeHeight * 0.16)
        badgeView.frame = CGRect(x: badgeOriginX, y: badgeOriginY, width: badgeWidth, height: badgeHeight)
        badgeView.layer.cornerRadius = badgeHeight / 2
        badgeLabel.font = UIFont.systemFont(ofSize: badgeHeight <= 11.5 ? 6.5 : 8.5, weight: .bold)
        badgeLabel.frame = badgeView.bounds.insetBy(dx: 1, dy: 0.5)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        hasCustomHighlight = false
        currentHighlight = nil
        badgeView.isHidden = true
        badgeLabel.text = nil
        badgeView.backgroundColor = .clear
        layoutRangeBand()
        updateBorderWidth()
    }

    override func configureAppearance() {
        super.configureAppearance()
        updateBorderWidth()
    }

    func apply(highlight: CommonCalendarDateHighlight?) {
        currentHighlight = highlight
        guard let highlight = highlight else {
            hasCustomHighlight = false
            badgeView.isHidden = true
            badgeLabel.text = nil
            badgeView.backgroundColor = .clear
            layoutRangeBand()
            updateBorderWidth()
            return
        }

        hasCustomHighlight = true
        if let text = highlight.badgeText, !text.isEmpty {
            badgeLabel.text = text
            badgeView.backgroundColor = highlight.badgeColor
            badgeView.isHidden = false
        } else {
            badgeView.isHidden = true
            badgeLabel.text = nil
        }
        layoutRangeBand()
        updateBorderWidth()
        setNeedsLayout()
    }

    private func layoutRangeBand() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        guard let highlight = currentHighlight,
              let rangePosition = highlight.rangePosition else {
            rangeBandLayer.isHidden = true
            return
        }

        let circleFrame = shapeLayer.frame
        let bandY = circleFrame.minY
        let bandHeight = circleFrame.height
        guard bandHeight > 0 else {
            rangeBandLayer.isHidden = true
            return
        }

        let bandColor = (highlight.rangeBandColor ?? UIColor(hex: "#EEF2FF")).cgColor
        rangeBandLayer.backgroundColor = bandColor

        switch rangePosition {
        case .single:
            rangeBandLayer.isHidden = true

        case .start:
            if highlight.roundRangeRightCap {
                rangeBandLayer.isHidden = true
            } else {
                rangeBandLayer.isHidden = false
                rangeBandLayer.frame = CGRect(
                    x: contentView.bounds.midX,
                    y: bandY,
                    width: max(0, contentView.bounds.width - contentView.bounds.midX),
                    height: bandHeight
                )
                rangeBandLayer.cornerRadius = 0
                rangeBandLayer.maskedCorners = []
            }

        case .end:
            if highlight.roundRangeLeftCap {
                rangeBandLayer.isHidden = true
            } else {
                rangeBandLayer.isHidden = false
                rangeBandLayer.frame = CGRect(
                    x: 0,
                    y: bandY,
                    width: contentView.bounds.midX,
                    height: bandHeight
                )
                rangeBandLayer.cornerRadius = 0
                rangeBandLayer.maskedCorners = []
            }

        case .middle:
            rangeBandLayer.isHidden = false
            let leftInset: CGFloat = highlight.roundRangeLeftCap ? 2 : 0
            let rightInset: CGFloat = highlight.roundRangeRightCap ? 2 : 0
            rangeBandLayer.frame = CGRect(
                x: leftInset,
                y: bandY,
                width: max(0, contentView.bounds.width - leftInset - rightInset),
                height: bandHeight
            )

            var corners: CACornerMask = []
            if highlight.roundRangeLeftCap {
                corners.formUnion([.layerMinXMinYCorner, .layerMinXMaxYCorner])
            }
            if highlight.roundRangeRightCap {
                corners.formUnion([.layerMaxXMinYCorner, .layerMaxXMaxYCorner])
            }
            rangeBandLayer.cornerRadius = corners.isEmpty ? 0 : bandHeight / 2
            rangeBandLayer.maskedCorners = corners
        }
    }

    private func updateBorderWidth() {
        let showSelectedBorder = hasCustomHighlight && isSelected && (currentHighlight?.rangePosition == nil)
        shapeLayer.lineWidth = showSelectedBorder ? 1.8 : 0.0
    }
}
