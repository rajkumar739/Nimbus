//
//  LeaveApplyViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation

public protocol LeaveApplyViewModelProtocol: AnyObject {
    var isLoading: Bool { get }
    var isCalendarLoading: Bool { get }
    var loadingMessage: String { get }
    var calendarDaysByKey: [String: EmployeeCalendarDayInfo] { get }
    var leaveCards: [LeaveBalanceCardItem] { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onCalendarLoadingChanged: ((Bool) -> Void)? { get set }
    var onCalendarDaysUpdated: (([String: EmployeeCalendarDayInfo]) -> Void)? { get set }
    var onLeaveBalancesUpdated: (([LeaveBalanceCardItem]) -> Void)? { get set }
    var onApplySuccess: ((_ message: String, _ totalLeaveDays: Int) -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }

    func fetchLeaveBalances()
    func calculateTotalLeaveDays(from startDate: Date, to endDate: Date) -> Int
    func calculateLeaveBreakdown(from startDate: Date?, to endDate: Date?) -> LeaveDateRangeSummary
    func formatAPIDate(_ date: Date) -> String
    func calendarDayInfo(for date: Date) -> EmployeeCalendarDayInfo?
    func fetchEmployeeCalendar(forBaseMonth baseMonth: Date)
    func fetchEmployeeCalendar(fromDate: String, toDate: String)
    func ensureCalendarLoaded(from startDate: Date, to endDate: Date)
    func applyLeave(
        leaveType: String,
        startDate: Date?,
        endDate: Date?,
        reason: String,
        remark: String,
        file: MultipartFormFile?
    )
}

public extension LeaveApplyViewModelProtocol {
    func applyLeave(
        leaveType: String,
        startDate: Date?,
        endDate: Date?,
        reason: String,
        remark: String = "",
        file: MultipartFormFile? = nil
    ) {
        applyLeave(
            leaveType: leaveType,
            startDate: startDate,
            endDate: endDate,
            reason: reason,
            remark: remark,
            file: file
        )
    }
}

public final class LeaveApplyViewModel: LeaveApplyViewModelProtocol {

    // MARK: - Dependencies

    private let leaveService: LeaveServiceProtocol
    private let sessionManager: SessionManagerProtocol
    private let calendar: Calendar

    private lazy var apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private lazy var serverDateInputFormatters: [DateFormatter] = {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ssXXXXX",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd"
        ]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = calendar.timeZone
            formatter.dateFormat = format
            return formatter
        }
    }()

    // MARK: - State

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var isCalendarLoading: Bool = false {
        didSet {
            onCalendarLoadingChanged?(isCalendarLoading)
        }
    }

    public let loadingMessage: String = "Submitting leave request..."
    public private(set) var calendarDaysByKey: [String: EmployeeCalendarDayInfo] = [:]
    public private(set) var leaveCards: [LeaveBalanceCardItem] = LeaveBalanceViewModel.defaultLeaveCards()

    private var inFlightCalendarRangeKeys: Set<String> = []
    private var fetchedCalendarRangeKeys: Set<String> = []
    private var isFetchingBalances: Bool = false

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onCalendarLoadingChanged: ((Bool) -> Void)?
    public var onCalendarDaysUpdated: (([String: EmployeeCalendarDayInfo]) -> Void)?
    public var onLeaveBalancesUpdated: (([LeaveBalanceCardItem]) -> Void)?
    public var onApplySuccess: ((_ message: String, _ totalLeaveDays: Int) -> Void)?
    public var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)?

    // MARK: - Initialization

    public init(
        leaveService: LeaveServiceProtocol = LeaveService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared,
        calendar: Calendar = .current
    ) {
        self.leaveService = leaveService
        self.sessionManager = sessionManager
        self.calendar = calendar
    }

    // MARK: - Calculations & Formatting

    /// Calculates inclusive calendar days between `startDate` and `endDate` (e.g. same day = 1, 2–3 Dec = 2).
    /// Returns `0` when `endDate` is earlier than `startDate`.
    public func calculateTotalLeaveDays(from startDate: Date, to endDate: Date) -> Int {
        let normalizedStart = calendar.startOfDay(for: startDate)
        let normalizedEnd = calendar.startOfDay(for: endDate)
        let dayDiff = calendar.dateComponents([.day], from: normalizedStart, to: normalizedEnd).day ?? 0
        guard dayDiff >= 0 else { return 0 }
        return dayDiff + 1
    }

    /// Calculates working leave days, week offs, and holidays within the selected date range.
    /// Week offs and public holidays inside the range are excluded from `leaveDays`.
    public func calculateLeaveBreakdown(from startDate: Date?, to endDate: Date?) -> LeaveDateRangeSummary {
        guard startDate != nil || endDate != nil else {
            return .empty
        }

        let rawStart = calendar.startOfDay(for: startDate ?? endDate!)
        let rawEnd = calendar.startOfDay(for: endDate ?? startDate!)
        let rangeStart = min(rawStart, rawEnd)
        let rangeEnd = max(rawStart, rawEnd)

        var totalCalendarDays = 0
        var leaveDays = 0
        var weekOffDays = 0
        var holidayDays = 0
        var restrictedHolidayDays = 0

        var cursor = rangeStart
        while cursor <= rangeEnd {
            totalCalendarDays += 1
            if let info = calendarDayInfo(for: cursor) {
                switch info.dayType {
                case .weekOff:
                    weekOffDays += 1
                case .holiday:
                    holidayDays += 1
                case .restrictedHoliday:
                    restrictedHolidayDays += 1
                    leaveDays += 1
                case .workingDay:
                    leaveDays += 1
                }
            } else {
                leaveDays += 1
            }

            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = nextDay
        }

        return LeaveDateRangeSummary(
            totalCalendarDays: totalCalendarDays,
            leaveDays: leaveDays,
            weekOffDays: weekOffDays,
            holidayDays: holidayDays,
            restrictedHolidayDays: restrictedHolidayDays
        )
    }

    /// Formats a `Date` to `"yyyy-MM-dd"` for the `/ApplyLeave` API.
    public func formatAPIDate(_ date: Date) -> String {
        return apiDateFormatter.string(from: date)
    }

    public func calendarDayInfo(for date: Date) -> EmployeeCalendarDayInfo? {
        let key = apiDateFormatter.string(from: calendar.startOfDay(for: date))
        return calendarDaysByKey[key]
    }

    // MARK: - Leave Balances Fetch

    public func fetchLeaveBalances() {
        guard !isFetchingBalances else { return }
        isFetchingBalances = true

        leaveService.getEmployeeLeave { [weak self] result in
            guard let self = self else { return }
            self.isFetchingBalances = false

            switch result {
            case .success(let response):
                if response.isBusinessSuccess, let data = response.data {
                    self.leaveCards = LeaveBalanceViewModel.mapLeaveCards(from: data)
                    self.onLeaveBalancesUpdated?(self.leaveCards)
                }

            case .failure(let error):
                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onErrorOccurred?(
                        AppConstants.Strings.sessionExpiredTitle,
                        error.localizedDescription,
                        true
                    )
                }
            }
        }
    }

    // MARK: - Employee Calendar Fetch

    public func fetchEmployeeCalendar(forBaseMonth baseMonth: Date) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone

        let today = gregorian.startOfDay(for: Date())
        let leftMonthComponents = gregorian.dateComponents([.year, .month], from: baseMonth)
        guard let leftMonthStart = gregorian.date(from: leftMonthComponents),
              let rightMonthStart = gregorian.date(byAdding: .month, value: 1, to: leftMonthStart),
              let rightMonthEnd = gregorian.date(byAdding: DateComponents(month: 1, day: -1), to: rightMonthStart) else {
            return
        }

        let isViewingCurrentMonth = gregorian.isDate(leftMonthStart, equalTo: today, toGranularity: .month)
        let fromDate = isViewingCurrentMonth ? today : leftMonthStart
        let fromDateText = apiDateFormatter.string(from: fromDate)
        let toDateText = apiDateFormatter.string(from: rightMonthEnd)

        fetchEmployeeCalendar(fromDate: fromDateText, toDate: toDateText)
    }

    public func ensureCalendarLoaded(from startDate: Date, to endDate: Date) {
        let today = calendar.startOfDay(for: Date())
        let rangeStart = max(today, min(calendar.startOfDay(for: startDate), calendar.startOfDay(for: endDate)))
        let rangeEnd = max(calendar.startOfDay(for: startDate), calendar.startOfDay(for: endDate))
        guard rangeStart <= rangeEnd else { return }

        var missingStart: Date?
        var cursor = rangeStart
        while cursor <= rangeEnd {
            let key = apiDateFormatter.string(from: cursor)
            if calendarDaysByKey[key] == nil {
                missingStart = cursor
                break
            }
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = nextDay
        }

        guard let fetchStart = missingStart else { return }
        let fromText = apiDateFormatter.string(from: fetchStart)
        let toText = apiDateFormatter.string(from: rangeEnd)
        fetchEmployeeCalendar(fromDate: fromText, toDate: toText)
    }

    public func fetchEmployeeCalendar(fromDate: String, toDate: String) {
        let trimmedFrom = fromDate.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTo = toDate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFrom.isEmpty, !trimmedTo.isEmpty else { return }

        let rangeKey = "\(trimmedFrom)_\(trimmedTo)"
        if fetchedCalendarRangeKeys.contains(rangeKey) || inFlightCalendarRangeKeys.contains(rangeKey) {
            return
        }

        inFlightCalendarRangeKeys.insert(rangeKey)
        isCalendarLoading = !inFlightCalendarRangeKeys.isEmpty

        leaveService.getEmployeeCalendar(fromDate: trimmedFrom, toDate: trimmedTo) { [weak self] result in
            guard let self = self else { return }

            self.inFlightCalendarRangeKeys.remove(rangeKey)
            self.isCalendarLoading = !self.inFlightCalendarRangeKeys.isEmpty

            switch result {
            case .success(let response):
                if response.isBusinessSuccess {
                    self.fetchedCalendarRangeKeys.insert(rangeKey)
                    self.mergeCalendarRecords(response.data ?? [])
                    self.onCalendarDaysUpdated?(self.calendarDaysByKey)
                }

            case .failure(let error):
                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onErrorOccurred?(
                        AppConstants.Strings.sessionExpiredTitle,
                        error.localizedDescription,
                        true
                    )
                }
            }
        }
    }

    private func mergeCalendarRecords(_ records: [EmployeeCalendarDayRecord]) {
        for record in records {
            guard let parsedDate = parseServerDate(record.calendarDate) else { continue }
            let normalizedDate = calendar.startOfDay(for: parsedDate)
            let dayKey = apiDateFormatter.string(from: normalizedDate)
            let dayType = EmployeeCalendarDayType(
                dayType: record.dayType,
                isWeekOff: record.isWeekOff,
                isHoliday: record.isHoliday,
                isRestrictedHoliday: record.isRestrictedHoliday
            )
            let rawDayType = record.dayType?.trimmingCharacters(in: .whitespacesAndNewlines)
            let dayTypeText = (rawDayType?.isEmpty == false) ? rawDayType! : dayType.displayTitle
            let eventTitle = resolvedEventTitle(for: record, dayType: dayType)

            calendarDaysByKey[dayKey] = EmployeeCalendarDayInfo(
                dayKey: dayKey,
                date: normalizedDate,
                dayType: dayType,
                dayTypeText: dayTypeText,
                eventTitle: eventTitle
            )
        }
    }

    private func resolvedEventTitle(for record: EmployeeCalendarDayRecord, dayType: EmployeeCalendarDayType) -> String? {
        let candidates: [String?]
        switch dayType {
        case .holiday:
            candidates = [record.holidayName, record.calendarTitle, record.holidayRemark]
        case .restrictedHoliday:
            candidates = [record.restrictedHolidayName, record.calendarTitle]
        case .weekOff:
            candidates = [record.weekOffName, record.calendarTitle]
        case .workingDay:
            candidates = [record.calendarTitle]
        }

        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    private func parseServerDate(_ rawValue: String?) -> Date? {
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        let normalized = trimmed.replacingOccurrences(
            of: #"\.[0-9]+"#,
            with: "",
            options: .regularExpression
        )
        for formatter in serverDateInputFormatters {
            if let date = formatter.date(from: normalized) {
                return date
            }
        }
        return nil
    }

    // MARK: - API Submission

    public func applyLeave(
        leaveType: String,
        startDate: Date?,
        endDate: Date?,
        reason: String,
        remark: String = "",
        file: MultipartFormFile? = nil
    ) {
        guard !isLoading else { return }

        let trimmedLeaveType = leaveType.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLeaveType.isEmpty else {
            onErrorOccurred?("Missing Information", "Please select a leave type.", false)
            return
        }

        guard let startDate = startDate else {
            onErrorOccurred?("Missing Information", "Please select a starting date.", false)
            return
        }

        guard let endDate = endDate else {
            onErrorOccurred?("Missing Information", "Please select an ending date.", false)
            return
        }

        let calendarDays = calculateTotalLeaveDays(from: startDate, to: endDate)
        guard calendarDays > 0 else {
            onErrorOccurred?("Invalid Dates", "End date cannot be earlier than start date.", false)
            return
        }

        let breakdown = calculateLeaveBreakdown(from: startDate, to: endDate)
        let netLeaveDays = breakdown.leaveDays
        guard netLeaveDays > 0 else {
            onErrorOccurred?(
                "No Working Days Selected",
                "The selected date range contains only week offs or holidays. Please include at least one working day.",
                false
            )
            return
        }

        let trimmedReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedReason.isEmpty else {
            onErrorOccurred?("Missing Information", "Please enter a reason for your leave.", false)
            return
        }

        let trimmedRemark = remark.trimmingCharacters(in: .whitespacesAndNewlines)

        let request = ApplyLeaveRequest(
            leaveType: trimmedLeaveType,
            startDate: formatAPIDate(startDate),
            endDate: formatAPIDate(endDate),
            totalLeave: String(netLeaveDays),
            reason: trimmedReason,
            remark: trimmedRemark,
            file: file
        )

        isLoading = true
        leaveService.applyLeave(request: request) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                if response.isBusinessSuccess {
                    let message = response.resolvedMessage
                        ?? "Your \(trimmedLeaveType) request has been sent for approval."
                    self.onApplySuccess?(message, netLeaveDays)
                } else {
                    let errorMessage = response.resolvedMessage ?? AppConstants.Strings.generalError
                    self.onErrorOccurred?("Leave Request Failed", errorMessage, false)
                }

            case .failure(let error):
                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onErrorOccurred?(
                        AppConstants.Strings.sessionExpiredTitle,
                        error.localizedDescription,
                        true
                    )
                } else {
                    self.onErrorOccurred?("Leave Request Failed", error.localizedDescription, false)
                }
            }
        }
    }
}
