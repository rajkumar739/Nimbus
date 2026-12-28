//
//  AttendanceViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import CoreLocation
import Foundation

public protocol AttendanceViewModelProtocol: AnyObject {
    var isLoading: Bool { get }
    var isHistoryLoading: Bool { get }
    var loadingMessage: String { get }
    var isCheckedIn: Bool { get }
    var todayCheckInTime: Date? { get }
    var todayCheckOutTime: Date? { get }
    var historyItems: [AttendanceHistoryItem] { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onHistoryLoadingChanged: ((Bool) -> Void)? { get set }
    var onHistoryUpdated: (([AttendanceHistoryItem]) -> Void)? { get set }
    var onCheckInSuccess: ((_ message: String, _ locationInfo: CurrentLocationInfo) -> Void)? { get set }
    var onCheckOutSuccess: ((_ message: String, _ locationInfo: CurrentLocationInfo) -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }

    func validateUnitForCheckIn(mode: AttendanceMode) -> Bool
    func checkIn(with locationInfo: CurrentLocationInfo, mode: AttendanceMode)
    func checkOut(with locationInfo: CurrentLocationInfo)
    func fetchAttendanceHistory(forMonthOf date: Date)
    func fetchAttendanceHistory(fromDate: String, toDate: String)
}

public extension AttendanceViewModelProtocol {
    func validateUnitForCheckIn() -> Bool {
        validateUnitForCheckIn(mode: .office)
    }

    func checkIn(with locationInfo: CurrentLocationInfo) {
        checkIn(with: locationInfo, mode: .office)
    }
}

public final class AttendanceViewModel: AttendanceViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let allowedCheckInRadiusMeters: CLLocationDistance = 500.0
    }

    private struct DailyAttendanceState: Codable {
        var isCheckedIn: Bool
        var checkInTimestamp: TimeInterval?
        var checkOutTimestamp: TimeInterval?
    }

    // MARK: - Formatters

    private static let queryDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let historyDateDisplayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "dd MMM · EEE"
        return formatter
    }()

    private static let bottomSheetDateDisplayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "dd MMM yyyy"
        return formatter
    }()

    private static let historyTimeDisplayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let serverDateInputFormatters: [DateFormatter] = {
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
            formatter.timeZone = TimeZone.current
            formatter.dateFormat = format
            return formatter
        }
    }()

    private static let serverTimeOnlyInputFormatters: [DateFormatter] = {
        let formats = [
            "HH:mm:ss",
            "HH:mm"
        ]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone.current
            formatter.dateFormat = format
            return formatter
        }
    }()

    // MARK: - Dependencies

    private let attendanceService: AttendanceServiceProtocol
    private let sessionManager: SessionManagerProtocol
    private let userDefaults: UserDefaults

    // MARK: - State

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var isHistoryLoading: Bool = false {
        didSet {
            onHistoryLoadingChanged?(isHistoryLoading)
        }
    }

    public private(set) var loadingMessage: String = "Checking in..."
    public private(set) var historyItems: [AttendanceHistoryItem] = []
    private var historyRequestToken: Int = 0
    private var inFlightHistoryRange: (fromDate: String, toDate: String)?
    private var fallbackDailyState = DailyAttendanceState(isCheckedIn: false, checkInTimestamp: nil, checkOutTimestamp: nil)

    public var isCheckedIn: Bool {
        loadDailyState().isCheckedIn
    }

    public var todayCheckInTime: Date? {
        loadDailyState().checkInTimestamp.map { Date(timeIntervalSince1970: $0) }
    }

    public var todayCheckOutTime: Date? {
        loadDailyState().checkOutTimestamp.map { Date(timeIntervalSince1970: $0) }
    }

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onHistoryLoadingChanged: ((Bool) -> Void)?
    public var onHistoryUpdated: (([AttendanceHistoryItem]) -> Void)?
    public var onCheckInSuccess: ((_ message: String, _ locationInfo: CurrentLocationInfo) -> Void)?
    public var onCheckOutSuccess: ((_ message: String, _ locationInfo: CurrentLocationInfo) -> Void)?
    public var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)?

    // MARK: - Initialization

    public init(
        attendanceService: AttendanceServiceProtocol = AttendanceService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared,
        userDefaults: UserDefaults = .standard
    ) {
        self.attendanceService = attendanceService
        self.sessionManager = sessionManager
        self.userDefaults = userDefaults
    }

    // MARK: - Validation

    /// Validates that the active session contains a unit code and valid unit coordinates for OFFICE check-in.
    public func validateUnitForCheckIn(mode: AttendanceMode) -> Bool {
        guard mode == .office else {
            return true
        }
        return resolvedUnitSessionData() != nil
    }

    // MARK: - Actions

    public func checkIn(with locationInfo: CurrentLocationInfo, mode: AttendanceMode) {
        guard !isLoading else { return }

        guard let userCoordinate = validatedCurrentCoordinate(from: locationInfo) else {
            return
        }

        let resolvedUnitCode: String?
        if mode == .office {
            guard let unitData = resolvedUnitSessionData() else {
                return
            }

            let userLocation = CLLocation(latitude: userCoordinate.latitude, longitude: userCoordinate.longitude)
            let unitLocation = CLLocation(latitude: unitData.coordinate.latitude, longitude: unitData.coordinate.longitude)
            let distanceInMeters = userLocation.distance(from: unitLocation)

            guard distanceInMeters <= Constants.allowedCheckInRadiusMeters else {
                let distanceText = Self.formattedDistance(distanceInMeters)
                let unitLocationName = sessionManager.unitLocation?.trimmingCharacters(in: .whitespacesAndNewlines)
                let unitDescriptor = (unitLocationName?.isEmpty == false)
                    ? "your assigned unit (\(unitLocationName!))"
                    : "your assigned unit"

                onErrorOccurred?(
                    "Outside Check-In Area",
                    "You are \(distanceText) away from \(unitDescriptor). Check-in is allowed only within \(Int(Constants.allowedCheckInRadiusMeters)) meters.",
                    false)
                return
            }

            resolvedUnitCode = String(unitData.unitCode)
        } else {
            // OUTDOOR and WFH do not accept unitCode.
            resolvedUnitCode = nil
        }

        let request = CheckInRequest(unitCode: resolvedUnitCode,attendanceType: mode.apiAttendanceType,latitude: userCoordinate.latitude,longitude: userCoordinate.longitude,location: resolvedLocationString(from: locationInfo))

        loadingMessage = "Checking in..."
        isLoading = true
        attendanceService.checkIn(request: request) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false
            self.handleAttendanceResult(
                result,
                failureTitle: "Check-In Failed",
                defaultSuccessMessage: "Checked in successfully."
            ) { message in
                var state = self.loadDailyState()
                state.isCheckedIn = true
                state.checkInTimestamp = Date().timeIntervalSince1970
                self.saveDailyState(state)
                self.onCheckInSuccess?(message, locationInfo)
            }
        }
    }

    public func checkOut(with locationInfo: CurrentLocationInfo) {
        guard !isLoading else { return }

        guard let userCoordinate = validatedCurrentCoordinate(from: locationInfo) else {
            return
        }

        let request = CheckOutRequest(latitude: userCoordinate.latitude,longitude: userCoordinate.longitude,location: resolvedLocationString(from: locationInfo))

        loadingMessage = "Checking out..."
        isLoading = true
        attendanceService.checkOut(request: request) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false
            self.handleAttendanceResult(
                result,
                failureTitle: "Check-Out Failed",
                defaultSuccessMessage: "Checked out successfully."
            ) { message in
                var state = self.loadDailyState()
                state.isCheckedIn = false
                state.checkOutTimestamp = Date().timeIntervalSince1970
                self.saveDailyState(state)
                self.onCheckOutSuccess?(message, locationInfo)
            }
        }
    }

    public func fetchAttendanceHistory(forMonthOf date: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone.current
        let components = calendar.dateComponents([.year, .month], from: date)
        guard let startOfMonth = calendar.date(from: components),
              let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth) else {
            return
        }

        let fromDate = Self.queryDateFormatter.string(from: startOfMonth)
        let toDate = Self.queryDateFormatter.string(from: endOfMonth)
        fetchAttendanceHistory(fromDate: fromDate, toDate: toDate)
    }

    public func fetchAttendanceHistory(fromDate: String, toDate: String) {
        let trimmedFrom = fromDate.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTo = toDate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFrom.isEmpty, !trimmedTo.isEmpty else { return }

        if isHistoryLoading,
           let active = inFlightHistoryRange,
           active.fromDate == trimmedFrom && active.toDate == trimmedTo {
            return
        }

        historyRequestToken += 1
        let requestToken = historyRequestToken
        inFlightHistoryRange = (fromDate: trimmedFrom, toDate: trimmedTo)
        isHistoryLoading = true

        attendanceService.getAttendanceHistory(fromDate: trimmedFrom, toDate: trimmedTo) { [weak self] result in
            guard let self = self else { return }
            guard requestToken == self.historyRequestToken else { return }

            self.inFlightHistoryRange = nil
            self.isHistoryLoading = false

            switch result {
            case .success(let response):
                if response.isBusinessSuccess {
                    let mapped = Self.mapHistoryItems(from: response.data ?? [])
                    self.historyItems = mapped
                    self.onHistoryUpdated?(mapped)
                } else {
                    self.historyItems = []
                    self.onHistoryUpdated?([])
                    let message = response.resolvedMessage ?? AppConstants.Strings.generalError
                    self.onErrorOccurred?("Attendance History", message, false)
                }

            case .failure(let error):
                self.historyItems = []
                self.onHistoryUpdated?([])
                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onErrorOccurred?(
                        AppConstants.Strings.sessionExpiredTitle,
                        error.localizedDescription,
                        true
                    )
                } else {
                    self.onErrorOccurred?("Attendance History", error.localizedDescription, false)
                }
            }
        }
    }

    // MARK: - Private Helpers

    private static func mapHistoryItems(from records: [AttendanceHistoryRecord]) -> [AttendanceHistoryItem] {
        struct SortableEntry {
            let item: AttendanceHistoryItem
            let sortDate: Date
            let attendanceId: Int
        }

        let entries: [SortableEntry] = records.map { record in
            let parsedAttendanceDate = parseServerDate(record.attendanceDate)
            let dayKey = parsedAttendanceDate.map { queryDateFormatter.string(from: $0) } ?? ""
            let rawDateText = record.attendanceDate?.trimmingCharacters(in: .whitespacesAndNewlines)
            let dateText = parsedAttendanceDate.map { historyDateDisplayFormatter.string(from: $0) }
                ?? ((rawDateText?.isEmpty == false) ? rawDateText! : "--")
            let attendanceDateText = parsedAttendanceDate.map { bottomSheetDateDisplayFormatter.string(from: $0) }
                ?? ((rawDateText?.isEmpty == false) ? rawDateText! : "--")

            let checkInText = formattedTime(from: record.checkInTime)
            let checkOutText = formattedTime(from: record.checkOutTime)
            let timeRange = formattedTimeRange(checkInText: checkInText, checkOutText: checkOutText)

            let status = AttendanceStatus(apiValue: record.attendanceStatus)
            let item = AttendanceHistoryItem(
                dayKey: dayKey,
                date: dateText,
                attendanceDateText: attendanceDateText,
                timeRange: timeRange,
                checkInTimeText: checkInText ?? "--:--",
                checkInLocation: record.checkInLocation,
                checkOutTimeText: checkOutText ?? "--:--",
                checkOutLocation: record.checkOutLocation,
                totalWorkingMinutes: record.totalWorkingMinutes,
                status: status,
                statusText: record.attendanceStatus,
                isRegularized: false
            )

            return SortableEntry(
                item: item,
                sortDate: parsedAttendanceDate ?? .distantPast,
                attendanceId: record.attendanceId ?? 0
            )
        }

        return entries
            .sorted { lhs, rhs in
                if lhs.sortDate != rhs.sortDate {
                    return lhs.sortDate > rhs.sortDate
                }
                return lhs.attendanceId > rhs.attendanceId
            }
            .map { $0.item }
    }

    private static func formattedTime(from rawValue: String?) -> String? {
        parseServerTime(rawValue).map { historyTimeDisplayFormatter.string(from: $0) }
    }

    private static func formattedTimeRange(checkInText: String?, checkOutText: String?) -> String {
        switch (checkInText, checkOutText) {
        case (let inTime?, let outTime?):
            return "\(inTime) – \(outTime)"
        case (let inTime?, nil):
            return inTime
        case (nil, let outTime?):
            return outTime
        case (nil, nil):
            return "--:--"
        }
    }

    private static func parseServerTime(_ rawValue: String?) -> Date? {
        if let parsed = parseServerDate(rawValue) {
            return parsed
        }
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        let normalized = trimmed.replacingOccurrences(
            of: #"\.[0-9]+"#,
            with: "",
            options: .regularExpression
        )
        for formatter in serverTimeOnlyInputFormatters {
            if let date = formatter.date(from: normalized) {
                return date
            }
        }
        return nil
    }

    private static func parseServerDate(_ rawValue: String?) -> Date? {
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }

        // Strip variable-length fractional seconds (e.g. ".37", ".657") while preserving any timezone suffix.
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

    private func validatedCurrentCoordinate(from locationInfo: CurrentLocationInfo) -> CLLocationCoordinate2D? {
        guard let coordinate = validatedCoordinate(latitude: locationInfo.latitude,longitude: locationInfo.longitude) else {
            onErrorOccurred?("Location Unavailable","Unable to determine valid GPS coordinates for your current location. Please try again.",false)
            return nil}
        return coordinate
    }

    private func resolvedLocationString(from locationInfo: CurrentLocationInfo) -> String {
        let trimmedAddress = locationInfo.address?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmedAddress?.isEmpty == false)
            ? trimmedAddress!
            : locationInfo.formattedCoordinates
    }

    private func handleAttendanceResult(
_ result: Result<CheckInResponse, NetworkError>,failureTitle: String,defaultSuccessMessage: String,onSuccess: (String) -> Void) {
        switch result {
        case .success(let response):
            if response.isBusinessSuccess {
                let message = response.resolvedMessage ?? defaultSuccessMessage
                onSuccess(message)
            } else {
                let errorMessage = response.resolvedMessage ?? AppConstants.Strings.generalError
                onErrorOccurred?(failureTitle, errorMessage, false)
            }

        case .failure(let error):
            if error.isAuthenticationFailure {
                sessionManager.clearSession()
                onErrorOccurred?(
                    AppConstants.Strings.sessionExpiredTitle,
                    error.localizedDescription,
                    true
                )
            } else {
                onErrorOccurred?(failureTitle, error.localizedDescription, false)
            }
        }
    }

    private func dailyStateStorageKey() -> String? {
        guard let empCode = sessionManager.empCode?.trimmingCharacters(in: .whitespacesAndNewlines),
              !empCode.isEmpty else {
            return nil
        }
        let compID = sessionManager.compID ?? 0
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        let dayKey = formatter.string(from: Date())
        return "Nimbus.AttendanceState.\(compID).\(empCode).\(dayKey)"
    }

    private func loadDailyState() -> DailyAttendanceState {
        guard let key = dailyStateStorageKey() else {
            return fallbackDailyState
        }
        guard let data = userDefaults.data(forKey: key),
              let state = try? JSONDecoder().decode(DailyAttendanceState.self, from: data) else {
            return DailyAttendanceState(isCheckedIn: false, checkInTimestamp: nil, checkOutTimestamp: nil)
        }
        return state
    }

    private func saveDailyState(_ state: DailyAttendanceState) {
        guard let key = dailyStateStorageKey() else {
            fallbackDailyState = state
            return
        }
        guard let data = try? JSONEncoder().encode(state) else {
            return
        }
        userDefaults.set(data, forKey: key)
    }

    // MARK: - Private Helpers

    private func resolvedUnitSessionData() -> (unitCode: Int, coordinate: CLLocationCoordinate2D)? {
        guard let unitCode = sessionManager.unitCode ?? sessionManager.currentSession?.unitCode else {
            onErrorOccurred?(
                "Check-In Failed",
                "Unit code is not available in your session. Please select your company again.",
                false)
            return nil
        }

        let unitLat = sessionManager.unitLatitude ?? sessionManager.currentSession?.unitLatitude
        let unitLng = sessionManager.unitLongitude ?? sessionManager.currentSession?.unitLongitude

        guard let coordinate = validatedCoordinate(latitude: unitLat, longitude: unitLng) else {
            onErrorOccurred?(
                "Unit Location Unavailable",
                "Unit location coordinates are missing or invalid. Please update the unit location or contact your administrator before checking in.",
                false
            )
            return nil
        }

        return (unitCode: unitCode, coordinate: coordinate)
    }

    private func validatedCoordinate(latitude: Double?, longitude: Double?) -> CLLocationCoordinate2D? {
        guard let latitude = latitude,
              let longitude = longitude,
              latitude.isFinite,
              longitude.isFinite,
              !(latitude == 0 && longitude == 0) else {
            return nil
        }

        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        guard CLLocationCoordinate2DIsValid(coordinate) else {
            return nil
        }
        return coordinate
    }

    private static func formattedDistance(_ meters: CLLocationDistance) -> String {
        let roundedMeters = Int(meters.rounded())
        if roundedMeters >= 1000 {
            let kilometers = meters / 1000.0
            return String(format: "%.2f km (%d meters)", kilometers, roundedMeters)
        }
        return "\(roundedMeters) meters"
    }
}
