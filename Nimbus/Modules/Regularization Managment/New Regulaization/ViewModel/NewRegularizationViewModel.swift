//
//  NewRegularizationViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public protocol NewRegularizationViewModelProtocol: AnyObject {
    var defaultInTime: String { get }
    var defaultOutTime: String { get }
    var defaultAttendanceType: String { get }
    var reasonPlaceholder: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onValidationErrorChanged: ((String?) -> Void)? { get set }
    var onSubmitSuccess: ((NewRegularizationFormData, String) -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }
    var onCancelRequested: (() -> Void)? { get set }

    func updateAttendanceDate(_ date: Date?, displayText: String)
    func updateInTime(_ date: Date, displayText: String)
    func updateOutTime(_ date: Date, displayText: String)
    func updateAttendanceType(_ value: String)
    func updateReason(_ value: String)
    func updateAttachment(fileName: String?, base64: String?)
    func submit()
    func cancel()
}

// MARK: - Concrete Implementation

public final class NewRegularizationViewModel: NewRegularizationViewModelProtocol {

    // MARK: - Dependencies

    private let regularizationService: RegularizationServiceProtocol
    private let sessionManager: SessionManagerProtocol
    private let calendar: Calendar

    // MARK: - Formatters

    private lazy var apiAttendanceDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private lazy var apiDateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return formatter
    }()

    private lazy var displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "dd MMM yyyy"
        return formatter
    }()

    private lazy var displayTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "hh:mm a"
        return formatter
    }()

    // MARK: - Properties

    public let defaultInTime: String = NewRegularizationFormData.default.inTime
    public let defaultOutTime: String = NewRegularizationFormData.default.outTime
    public let defaultAttendanceType: String = NewRegularizationFormData.default.attendanceType
    public let reasonPlaceholder: String = "e.g. Forgot to check in"
    public let loadingMessage: String = "Submitting regularization request..."

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    private var formData: NewRegularizationFormData = .default
    private var selectedAttendanceDate: Date?
    private var selectedInTimeDate: Date?
    private var selectedOutTimeDate: Date?

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onValidationErrorChanged: ((String?) -> Void)?
    public var onSubmitSuccess: ((NewRegularizationFormData, String) -> Void)?
    public var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)?
    public var onCancelRequested: (() -> Void)?

    // MARK: - Initialization

    public init(
        regularizationService: RegularizationServiceProtocol = RegularizationService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared,
        calendar: Calendar = .current
    ) {
        self.regularizationService = regularizationService
        self.sessionManager = sessionManager
        self.calendar = calendar
    }

    // MARK: - Updates

    public func updateAttendanceDate(_ date: Date?, displayText: String) {
        selectedAttendanceDate = date
        let trimmed = displayText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            formData.attendanceDate = trimmed
        } else if let date = date {
            formData.attendanceDate = displayDateFormatter.string(from: date)
        } else {
            formData.attendanceDate = ""
        }
    }

    public func updateInTime(_ date: Date, displayText: String) {
        selectedInTimeDate = date
        let trimmed = displayText.trimmingCharacters(in: .whitespacesAndNewlines)
        formData.inTime = trimmed.isEmpty ? displayTimeFormatter.string(from: date) : trimmed
    }

    public func updateOutTime(_ date: Date, displayText: String) {
        selectedOutTimeDate = date
        let trimmed = displayText.trimmingCharacters(in: .whitespacesAndNewlines)
        formData.outTime = trimmed.isEmpty ? displayTimeFormatter.string(from: date) : trimmed
    }

    public func updateAttendanceType(_ value: String) {
        formData.attendanceType = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func updateReason(_ value: String) {
        formData.reason = value
        if !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            onValidationErrorChanged?(nil)
        }
    }

    public func updateAttachment(fileName: String?, base64: String?) {
        formData.attachmentFileName = fileName
        formData.attachmentBase64 = base64
    }

    // MARK: - Date Formatting Helpers

    private func combine(date: Date, time: Date, includeSubminutePrecision: Bool) -> Date {
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        let timeComponents = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: time)

        var merged = DateComponents()
        merged.calendar = calendar
        merged.timeZone = calendar.timeZone
        merged.year = dateComponents.year
        merged.month = dateComponents.month
        merged.day = dateComponents.day
        merged.hour = timeComponents.hour ?? 0
        merged.minute = timeComponents.minute ?? 0
        merged.second = includeSubminutePrecision ? (timeComponents.second ?? 0) : 0
        merged.nanosecond = includeSubminutePrecision ? (timeComponents.nanosecond ?? 0) : 0

        return calendar.date(from: merged) ?? date
    }

    private func resolvedTimeDate(explicit: Date?, fallbackText: String, defaultText: String) -> Date? {
        if let explicit = explicit {
            return explicit
        }
        let candidate = fallbackText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !candidate.isEmpty, let parsed = displayTimeFormatter.date(from: candidate) {
            return parsed
        }
        return displayTimeFormatter.date(from: defaultText)
    }

    // MARK: - Actions

    public func submit() {
        guard !isLoading else { return }

        guard let attendanceDate = selectedAttendanceDate else {
            onErrorOccurred?("Missing Information", "Please select an attendance date.", false)
            return
        }

        guard let inTimeSource = resolvedTimeDate(
            explicit: selectedInTimeDate,
            fallbackText: formData.inTime,
            defaultText: defaultInTime
        ) else {
            onErrorOccurred?("Missing Information", "Please select an in time.", false)
            return
        }

        guard let outTimeSource = resolvedTimeDate(
            explicit: selectedOutTimeDate,
            fallbackText: formData.outTime,
            defaultText: defaultOutTime
        ) else {
            onErrorOccurred?("Missing Information", "Please select an out time.", false)
            return
        }

        let checkInDateTime = combine(date: attendanceDate, time: inTimeSource, includeSubminutePrecision: false)
        let checkOutDateTime = combine(date: attendanceDate, time: outTimeSource, includeSubminutePrecision: false)

        guard checkOutDateTime >= checkInDateTime else {
            onErrorOccurred?("Invalid Time", "Out time cannot be earlier than in time.", false)
            return
        }

        let resolvedAttendanceType = formData.attendanceType.isEmpty ? defaultAttendanceType : formData.attendanceType
        guard !resolvedAttendanceType.isEmpty else {
            onErrorOccurred?("Missing Information", "Please select an attendance type.", false)
            return
        }

        let trimmedReason = formData.reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedReason.isEmpty else {
            onValidationErrorChanged?("Please enter a reason.")
            return
        }

        onValidationErrorChanged?(nil)

        // Format `attendanceDate` as yyyy-MM-dd and combine it with selected in/out times
        // formatted as yyyy-MM-dd'T'HH:mm:ss for `requestedCheckInTime` / `requestedCheckOutTime`.
        let formattedAttendanceDate = apiAttendanceDateFormatter.string(from: attendanceDate)
        let formattedCheckInTime = apiDateTimeFormatter.string(from: checkInDateTime)
        let formattedCheckOutTime = apiDateTimeFormatter.string(from: checkOutDateTime)

        let trimmedAttachment = formData.attachmentBase64?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let resolvedUnitCode = (sessionManager.unitCode ?? sessionManager.currentSession?.unitCode).map(String.init) ?? ""

        let request = ApplyRegularizationRequest(
            attendanceDate: formattedAttendanceDate,
            reason: trimmedReason,
            requestedCheckInTime: formattedCheckInTime,
            requestedCheckOutTime: formattedCheckOutTime,
            attachment: trimmedAttachment,
            attendanceType: resolvedAttendanceType,
            unitCode: resolvedUnitCode
        )

        let submittedFormData = NewRegularizationFormData(
            attendanceDate: formData.attendanceDate.isEmpty ? displayDateFormatter.string(from: attendanceDate) : formData.attendanceDate,
            inTime: formData.inTime.isEmpty ? defaultInTime : formData.inTime,
            outTime: formData.outTime.isEmpty ? defaultOutTime : formData.outTime,
            attendanceType: resolvedAttendanceType,
            reason: trimmedReason,
            attachmentFileName: formData.attachmentFileName,
            attachmentBase64: formData.attachmentBase64
        )

        isLoading = true
        regularizationService.applyRegularization(request: request) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                if response.isBusinessSuccess {
                    let message = response.resolvedMessage
                        ?? "Your regularization request has been submitted for approval."
                    self.onSubmitSuccess?(submittedFormData, message)
                } else {
                    let errorMessage = response.resolvedMessage ?? AppConstants.Strings.generalError
                    self.onErrorOccurred?("Regularization Failed", errorMessage, false)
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
                    self.onErrorOccurred?("Regularization Failed", error.localizedDescription, false)
                }
            }
        }
    }

    public func cancel() {
        onCancelRequested?()
    }
}
