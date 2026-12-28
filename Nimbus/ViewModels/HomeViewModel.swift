//
//  HomeViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 17/12/26.
//

import Foundation

public protocol HomeViewModelProtocol: AnyObject {
    var isLoading: Bool { get }
    var attendanceStatusData: AttendanceStatusData? { get }
    var greetingText: String { get }
    var employeeSubtitleText: String { get }
    var todayDateText: String { get }
    var statusBadgeText: String { get }
    var checkInTimeText: String { get }
    var checkOutTimeText: String { get }
    var workingHoursText: String { get }
    var punchButtonTitle: String { get }
    var isPunchButtonEnabled: Bool { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onStatusUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }

    func fetchAttendanceStatus()
}

public final class HomeViewModel: HomeViewModelProtocol {

    // MARK: - Constants

    private enum Constants {
        static let emptyTimePlaceholder = "--:--"
        static let errorTitle = "Attendance Status"
    }

    // MARK: - Formatters

    private static let timeOutputFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let headerDateOutputFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "EEEE, d MMMM yyyy"
        return formatter
    }()

    private static let inputDateFormatters: [DateFormatter] = {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ssXXXXX",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd"
        ]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone.current
            formatter.dateFormat = format
            return formatter
        }
    }()

    // MARK: - Dependencies

    private let attendanceService: AttendanceServiceProtocol
    private let sessionManager: SessionManagerProtocol

    // MARK: - State

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var attendanceStatusData: AttendanceStatusData?

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onStatusUpdated: (() -> Void)?
    public var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)?

    // MARK: - Initialization

    public init(
        attendanceService: AttendanceServiceProtocol = AttendanceService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        self.attendanceService = attendanceService
        self.sessionManager = sessionManager
    }

    // MARK: - Formatted Display Properties

    public var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let prefix: String
        switch hour {
        case 0..<12:
            prefix = "Good morning"
        case 12..<17:
            prefix = "Good afternoon"
        default:
            prefix = "Good evening"
        }

        if let fullName = nonEmpty(sessionManager.employeeName),
           let firstName = fullName.components(separatedBy: .whitespacesAndNewlines).first(where: { !$0.isEmpty }) {
            return "\(prefix), \(firstName)"
        }
        return prefix
    }

    public var employeeSubtitleText: String {
        let code = nonEmpty(sessionManager.empCode) ?? nonEmpty(attendanceStatusData?.empCode)
        let role = nonEmpty(sessionManager.employeeRole) ?? nonEmpty(sessionManager.compName)
        let parts = [code, role].compactMap { $0 }
        return parts.isEmpty ? "Employee" : parts.joined(separator: " · ")
    }

    public var todayDateText: String {
        let date = Self.parseDate(from: attendanceStatusData?.attendanceDate) ?? Date()
        return Self.headerDateOutputFormatter.string(from: date)
    }

    public var statusBadgeText: String {
        let normalized = normalizedPunchStatus
        switch normalized {
        case "punchedin", "checkedin", "punched_in", "checked_in":
            return "Checked In"
        case "punchedout", "checkedout", "punched_out", "checked_out":
            return "Punched Out"
        case "notpunchedin", "notcheckedin", "not_punched_in", "not_checked_in":
            return "Not Checked In"
        default:
            if let raw = nonEmpty(attendanceStatusData?.punchStatus) {
                return raw
            }
            if attendanceStatusData?.canPunchOut == true {
                return "Checked In"
            }
            if attendanceStatusData?.canPunchIn == false,
               nonEmpty(attendanceStatusData?.checkOutTime) != nil {
                return "Punched Out"
            }
            return "Not Checked In"
        }
    }

    public var checkInTimeText: String {
        formattedTime(from: attendanceStatusData?.checkInTime)
    }

    public var checkOutTimeText: String {
        formattedTime(from: attendanceStatusData?.checkOutTime)
    }

    public var workingHoursText: String {
        guard let totalMinutes = attendanceStatusData?.totalWorkingMinutes, totalMinutes >= 0 else {
            return Constants.emptyTimePlaceholder
        }
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return String(format: "%02d:%02d", hours, minutes)
    }

    public var punchButtonTitle: String {
        guard let data = attendanceStatusData else {
            return "Check In"
        }
        if data.canPunchOut == true {
            return "Check Out"
        }
        if data.canPunchIn == true {
            return "Check In"
        }
        if data.canPunchIn == false && data.canPunchOut == false {
            return statusBadgeText == "Not Checked In" ? "Unavailable" : statusBadgeText
        }
        switch normalizedPunchStatus {
        case "punchedin", "checkedin", "punched_in", "checked_in":
            return "Check Out"
        case "punchedout", "checkedout", "punched_out", "checked_out":
            return "Punched Out"
        default:
            return "Check In"
        }
    }

    public var isPunchButtonEnabled: Bool {
        guard let data = attendanceStatusData else {
            return true
        }
        if data.canPunchIn == true || data.canPunchOut == true {
            return true
        }
        if data.canPunchIn == false && data.canPunchOut == false {
            return false
        }
        return normalizedPunchStatus != "punchedout" && normalizedPunchStatus != "checkedout"
    }

    // MARK: - Actions

    public func fetchAttendanceStatus() {
        guard !isLoading else { return }

        isLoading = true
        attendanceService.getAttendanceStatus { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                if response.isBusinessSuccess {
                    self.attendanceStatusData = response.data
                    self.onStatusUpdated?()
                } else {
                    self.onStatusUpdated?()
                    let message = response.resolvedMessage ?? AppConstants.Strings.generalError
                    self.onErrorOccurred?(Constants.errorTitle, message, false)
                }

            case .failure(let error):
                self.onStatusUpdated?()
                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onErrorOccurred?(
                        AppConstants.Strings.sessionExpiredTitle,
                        error.localizedDescription,
                        true
                    )
                } else {
                    self.onErrorOccurred?(Constants.errorTitle, error.localizedDescription, false)
                }
            }
        }
    }

    // MARK: - Private Helpers

    private var normalizedPunchStatus: String? {
        nonEmpty(attendanceStatusData?.punchStatus)?.lowercased()
    }

    private func nonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private func formattedTime(from rawValue: String?) -> String {
        guard let date = Self.parseDate(from: rawValue) else {
            return Constants.emptyTimePlaceholder
        }
        return Self.timeOutputFormatter.string(from: date)
    }

    private static func parseDate(from rawValue: String?) -> Date? {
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

        for formatter in inputDateFormatters {
            if let date = formatter.date(from: normalized) {
                return date
            }
        }
        return nil
    }
}
