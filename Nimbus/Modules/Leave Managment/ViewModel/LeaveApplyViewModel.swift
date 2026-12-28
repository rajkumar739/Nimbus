//
//  LeaveApplyViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation

public protocol LeaveApplyViewModelProtocol: AnyObject {
    var isLoading: Bool { get }
    var loadingMessage: String { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onApplySuccess: ((_ message: String, _ totalLeaveDays: Int) -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }

    func calculateTotalLeaveDays(from startDate: Date, to endDate: Date) -> Int
    func formatAPIDate(_ date: Date) -> String
    func applyLeave(
        leaveType: String,
        startDate: Date?,
        endDate: Date?,
        reason: String,
        fileBase64: String?
    )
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
        formatter.dateFormat = "yyyy-MM-dd'T'00:00:00"
        return formatter
    }()

    // MARK: - State

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public let loadingMessage: String = "Submitting leave request..."

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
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

    /// Formats a `Date` to `"yyyy-MM-dd'T'00:00:00"` for the `/ApplyLeave` API.
    public func formatAPIDate(_ date: Date) -> String {
        return apiDateFormatter.string(from: date)
    }

    // MARK: - API Submission

    public func applyLeave(
        leaveType: String,
        startDate: Date?,
        endDate: Date?,
        reason: String,
        fileBase64: String?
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

        let totalDays = calculateTotalLeaveDays(from: startDate, to: endDate)
        guard totalDays > 0 else {
            onErrorOccurred?("Invalid Dates", "End date cannot be earlier than start date.", false)
            return
        }

        let trimmedReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedReason.isEmpty else {
            onErrorOccurred?("Missing Information", "Please enter a reason for your leave.", false)
            return
        }

        // Attachment is optional; send empty string when no file is attached.
        let trimmedFile = fileBase64?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let request = ApplyLeaveRequest(
            leaveType: trimmedLeaveType,
            startDate: formatAPIDate(startDate),
            endDate: formatAPIDate(endDate),
            totalLeave: String(totalDays),
            reason: trimmedReason,
            file: trimmedFile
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
                    self.onApplySuccess?(message, totalDays)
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
