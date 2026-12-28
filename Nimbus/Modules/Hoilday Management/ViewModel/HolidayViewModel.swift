//
//  HolidayViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 15/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol HolidayViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var currentYearText: String { get }
    var isLoadingStates: Bool { get }
    var isLoadingHolidays: Bool { get }
    var states: [HolidayState] { get }
    var selectedState: HolidayState? { get }
    var selectedStateDisplayText: String { get }
    var isHolidayListEmpty: Bool { get }

    // Bindings
    var onStatesLoadingChanged: ((Bool) -> Void)? { get set }
    var onHolidaysLoadingChanged: ((Bool) -> Void)? { get set }
    var onStatesUpdated: (() -> Void)? { get set }
    var onHolidaysUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    // Actions
    func loadHolidays()
    func fetchHolidayStates()
    func fetchHolidayCalendar(stateCode: Int?)
    func updateSegmentIndex(_ index: Int)
    func updateStateQuery(_ query: String)
    func selectStateOption(at index: Int)

    // Table Helpers - States Dropdown
    func numberOfStateOptions() -> Int
    func stateOptionTitle(at index: Int) -> String

    // Table Helpers - Holidays List
    func numberOfHolidaySections() -> Int
    func numberOfHolidayRows(in section: Int) -> Int
    func holidaySectionTitle(at section: Int) -> String
    func holidayItem(atSection section: Int, row: Int) -> HolidayCalendarItem?
}

// MARK: - Concrete Implementation

public final class HolidayViewModel: HolidayViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let allStatesOption = "All States"
        public static let fetchStatesErrorTitle = "Unable to Fetch States"
        public static let fetchHolidaysErrorTitle = "Unable to Fetch Holidays"
    }

    // MARK: - Date Formatters

    private static let inputDateFormatters: [DateFormatter] = {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ssXXXXX",
            "yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX",
            "yyyy-MM-dd"
        ]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = format
            return formatter
        }
    }()

    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "d MMM yyyy"
        return formatter
    }()

    private static let weekdayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEEE"
        return formatter
    }()

    private static let monthYearFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMMM yyyy"
        return formatter
    }()

    // MARK: - Dependencies

    private let holidayService: HolidayServiceProtocol

    // MARK: - Public Properties

    public let screenTitle: String = "Holiday calendar"
    public let currentYearText: String = "2026"

    public private(set) var isLoadingStates: Bool = false {
        didSet {
            onStatesLoadingChanged?(isLoadingStates)
        }
    }

    public private(set) var isLoadingHolidays: Bool = false {
        didSet {
            onHolidaysLoadingChanged?(isLoadingHolidays)
        }
    }

    public private(set) var states: [HolidayState] = []
    public private(set) var selectedState: HolidayState?

    public var selectedStateDisplayText: String {
        return selectedState?.displayName ?? ""
    }

    public var isHolidayListEmpty: Bool {
        return filteredSections.isEmpty
    }

    // MARK: - Bindings

    public var onStatesLoadingChanged: ((Bool) -> Void)?
    public var onHolidaysLoadingChanged: ((Bool) -> Void)?
    public var onStatesUpdated: (() -> Void)?
    public var onHolidaysUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Private State

    private var allHolidays: [HolidayCalendarItem] = []
    private var filteredSections: [HolidayCalendarSection] = []
    private var isStateOnlyFilter: Bool = false
    private var stateQuery: String = ""
    private var calendarRequestToken: Int = 0

    // MARK: - Initialization

    public init(holidayService: HolidayServiceProtocol = HolidayService()) {
        self.holidayService = holidayService
    }

    // MARK: - Actions

    public func loadHolidays() {
        fetchHolidayCalendar(stateCode: selectedState?.stateCode, showErrorOnFailure: false)
    }

    public func fetchHolidayStates() {
        guard !isLoadingStates else { return }

        isLoadingStates = true
        holidayService.fetchHolidayStates { [weak self] result in
            guard let self = self else { return }
            self.isLoadingStates = false

            switch result {
            case .success(let response):
                self.handleStatesResponse(response)

            case .failure(let error):
                // NetworkManager already notifies SessionManager for 401/expired tokens;
                // SceneDelegate handles presenting the global session-expired prompt.
                guard !error.isAuthenticationFailure else { return }
                self.onErrorOccurred?(
                    Constants.fetchStatesErrorTitle,
                    error.localizedDescription
                )
            }
        }
    }

    public func fetchHolidayCalendar(stateCode: Int?) {
        fetchHolidayCalendar(stateCode: stateCode, showErrorOnFailure: true)
    }

    private func fetchHolidayCalendar(stateCode: Int?, showErrorOnFailure: Bool) {
        calendarRequestToken += 1
        let requestToken = calendarRequestToken

        isLoadingHolidays = true
        holidayService.fetchHolidayCalendar(stateCode: stateCode) { [weak self] result in
            guard let self = self else { return }
            guard requestToken == self.calendarRequestToken else { return }

            self.isLoadingHolidays = false

            switch result {
            case .success(let response):
                self.handleCalendarResponse(response, showErrorOnFailure: showErrorOnFailure)

            case .failure(let error):
                self.allHolidays = []
                self.applyFilters()

                guard !error.isAuthenticationFailure else { return }
                if showErrorOnFailure {
                    self.onErrorOccurred?(
                        Constants.fetchHolidaysErrorTitle,
                        error.localizedDescription
                    )
                }
            }
        }
    }

    public func updateSegmentIndex(_ index: Int) {
        isStateOnlyFilter = (index == 1)
        applyFilters()
    }

    public func updateStateQuery(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if let current = selectedState,
           current.displayName.caseInsensitiveCompare(trimmed) != .orderedSame {
            selectedState = nil
        }
        stateQuery = trimmed
        applyFilters()
    }

    public func selectStateOption(at index: Int) {
        if index == 0 {
            selectedState = nil
            stateQuery = ""
            fetchHolidayCalendar(stateCode: nil, showErrorOnFailure: true)
            return
        }

        let stateIndex = index - 1
        guard stateIndex >= 0, stateIndex < states.count else { return }
        let state = states[stateIndex]
        selectedState = state
        stateQuery = state.displayName
        fetchHolidayCalendar(stateCode: state.stateCode, showErrorOnFailure: true)
    }

    // MARK: - Table Helpers - States Dropdown

    public func numberOfStateOptions() -> Int {
        return 1 + states.count
    }

    public func stateOptionTitle(at index: Int) -> String {
        if index == 0 {
            return Constants.allStatesOption
        }
        let stateIndex = index - 1
        guard stateIndex >= 0, stateIndex < states.count else { return "" }
        return states[stateIndex].displayName
    }

    // MARK: - Table Helpers - Holidays List

    public func numberOfHolidaySections() -> Int {
        return filteredSections.count
    }

    public func numberOfHolidayRows(in section: Int) -> Int {
        guard section >= 0, section < filteredSections.count else { return 0 }
        return filteredSections[section].items.count
    }

    public func holidaySectionTitle(at section: Int) -> String {
        guard section >= 0, section < filteredSections.count else { return "" }
        return filteredSections[section].monthYear
    }

    public func holidayItem(atSection section: Int, row: Int) -> HolidayCalendarItem? {
        guard section >= 0, section < filteredSections.count else { return nil }
        let items = filteredSections[section].items
        guard row >= 0, row < items.count else { return nil }
        return items[row]
    }

    // MARK: - Private Helpers

    private func handleStatesResponse(_ response: HolidayStatesResponse) {
        guard response.isBusinessSuccess else {
            let message = response.resolvedMessage ?? AppConstants.Strings.generalError
            onErrorOccurred?(Constants.fetchStatesErrorTitle, message)
            return
        }

        let validStates = (response.data ?? []).filter { !$0.displayName.isEmpty }
        states = validStates
        onStatesUpdated?()
    }

    private func handleCalendarResponse(_ response: HolidayCalendarResponse, showErrorOnFailure: Bool) {
        guard response.isBusinessSuccess else {
            allHolidays = []
            applyFilters()
            if showErrorOnFailure {
                let message = response.resolvedMessage ?? AppConstants.Strings.generalError
                onErrorOccurred?(Constants.fetchHolidaysErrorTitle, message)
            }
            return
        }

        allHolidays = (response.data ?? []).compactMap { mapCalendarItem(from: $0) }
        applyFilters()
    }

    private func mapCalendarItem(from record: HolidayCalendarRecord) -> HolidayCalendarItem? {
        let name = record.holidayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let parsedDate = Self.parseHolidayDate(record.holidayDate)
        let formattedDate = parsedDate.map { Self.displayDateFormatter.string(from: $0) } ?? ""
        let rawDayName = record.dayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let dateText: String
        if !rawDayName.isEmpty && !formattedDate.isEmpty {
            dateText = "\(rawDayName), \(formattedDate)"
        } else if let parsedDate = parsedDate, !formattedDate.isEmpty {
            let weekday = Self.weekdayFormatter.string(from: parsedDate)
            dateText = "\(weekday), \(formattedDate)"
        } else if !rawDayName.isEmpty {
            dateText = rawDayName
        } else {
            dateText = record.holidayDate?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }

        guard !name.isEmpty || !dateText.isEmpty else { return nil }

        let rawMonthYear = record.monthYear?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let monthYear: String
        if !rawMonthYear.isEmpty {
            monthYear = rawMonthYear
        } else if let parsedDate = parsedDate {
            monthYear = Self.monthYearFormatter.string(from: parsedDate)
        } else {
            monthYear = "Holidays"
        }

        let recordState = record.stateName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedState = (recordState?.isEmpty == false ? recordState : nil) ?? selectedState?.displayName

        return HolidayCalendarItem(
            id: record.id,
            name: name,
            dateText: dateText,
            monthYear: monthYear,
            remark: record.remark,
            isWeekend: record.isWeekend ?? false,
            state: resolvedState
        )
    }

    private static func parseHolidayDate(_ rawValue: String?) -> Date? {
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }

        for formatter in inputDateFormatters {
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = isoFormatter.date(from: trimmed) {
            return date
        }

        isoFormatter.formatOptions = [.withInternetDateTime]
        return isoFormatter.date(from: trimmed)
    }

    private func applyFilters() {
        let normalizedQuery = stateQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let matchingItems = allHolidays.filter { item in
            if isStateOnlyFilter && !item.isStateHoliday {
                return false
            }
            if !normalizedQuery.isEmpty {
                if let itemState = item.state?.lowercased() {
                    return itemState.contains(normalizedQuery)
                }
                return !isStateOnlyFilter
            }
            return true
        }

        var sectionOrder: [String] = []
        var grouped: [String: [HolidayCalendarItem]] = [:]

        for item in matchingItems {
            if grouped[item.monthYear] == nil {
                sectionOrder.append(item.monthYear)
                grouped[item.monthYear] = []
            }
            grouped[item.monthYear]?.append(item)
        }

        filteredSections = sectionOrder.map { monthYear in
            HolidayCalendarSection(monthYear: monthYear, items: grouped[monthYear] ?? [])
        }

        onHolidaysUpdated?()
    }
}
