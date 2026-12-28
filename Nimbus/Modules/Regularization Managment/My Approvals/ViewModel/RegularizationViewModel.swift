//
//  RegularizationViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 03/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public protocol RegularizationViewModelProtocol: AnyObject {
    var selectedTab: RegularizationTab { get }
    var selectedRole: RegularizationRole { get }
    var selectedStatus: RegularizationStatus { get }
    var isLoading: Bool { get }
    var isRequestsEmpty: Bool { get }
    var loadingMessage: String { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onActionFeedback: ((String, String) -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }
    var onNavigateToDetails: ((RequestDetailItem) -> Void)? { get set }

    func loadRequests()
    func selectTab(_ tab: RegularizationTab)
    func selectRole(at index: Int)
    func selectStatus(at index: Int)

    func numberOfRoles() -> Int
    func roleTitle(at index: Int) -> String
    func isRoleSelected(at index: Int) -> Bool

    func numberOfStatuses() -> Int
    func statusTitle(at index: Int) -> String
    func isStatusSelected(at index: Int) -> Bool

    func pendingBadgeText() -> String
    func emptyStateMessage() -> String
    func numberOfRequests() -> Int
    func request(at indexPath: IndexPath) -> RegularizationRequestItem?
    func shouldShowActionButtons(for item: RegularizationRequestItem) -> Bool

    func approveRequest(at indexPath: IndexPath)
    func rejectRequest(at indexPath: IndexPath)
    func processRequest(at indexPath: IndexPath, action: RegularizationApprovalAction, remarks: String)
    func viewDetails(at indexPath: IndexPath)
}

// MARK: - Concrete Implementation

public final class RegularizationViewModel: RegularizationViewModelProtocol {

    // MARK: - Formatters

    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "dd MMM yyyy"
        return formatter
    }()

    private static let displayTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "hh:mm a"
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

    // MARK: - Dependencies

    private let regularizationService: RegularizationServiceProtocol
    private let sessionManager: SessionManagerProtocol

    // MARK: - Properties

    public private(set) var selectedTab: RegularizationTab = .approvals
    public private(set) var selectedRole: RegularizationRole = .manager
    public private(set) var selectedStatus: RegularizationStatus = .pending
    public private(set) var loadingMessage: String = "Please wait..."
    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public var isRequestsEmpty: Bool {
        return !isLoading && filteredRequests.isEmpty
    }

    private let roles: [RegularizationRole] = RegularizationRole.allCases
    private let statuses: [RegularizationStatus] = RegularizationStatus.allCases
    private var allRequests: [RegularizationRequestItem] = [] {
        didSet {
            onDataUpdated?()
        }
    }

    private var activeLoadRequestID: UUID?

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onActionFeedback: ((String, String) -> Void)?
    public var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)?
    public var onNavigateToDetails: ((RequestDetailItem) -> Void)?

    // MARK: - Initialization

    public init(regularizationService: RegularizationServiceProtocol = RegularizationService(),sessionManager: SessionManagerProtocol = SessionManager.shared) {
        self.regularizationService = regularizationService
        self.sessionManager = sessionManager
    }

    // MARK: - Data Loading

    public func loadRequests() {
        let requestedStatus = selectedStatus
        let requestID = UUID()
        activeLoadRequestID = requestID

        loadingMessage = "Please wait..."
        isLoading = true
        regularizationService.getPendingRegularizations(approvalStatus: requestedStatus.apiApprovalStatus) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self = self, self.activeLoadRequestID == requestID else { return }
                self.isLoading = false

                switch result {
                case .success(let response):
                    if response.isBusinessSuccess {
                        let records = response.data ?? []
                        self.allRequests = records.map(Self.mapRecordToItem)
                    } else {
                        self.allRequests = []
                        let message = response.resolvedMessage ?? AppConstants.Strings.generalError
                        self.onErrorOccurred?("Unable to Load Approvals", message, false)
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
                        self.allRequests = []
                        self.onErrorOccurred?("Unable to Load Approvals", error.localizedDescription, false)
                    }
                }
            }
        }
    }

    // MARK: - Selection

    public func selectTab(_ tab: RegularizationTab) {
        guard selectedTab != tab else { return }
        selectedTab = tab
        onDataUpdated?()
    }

    public func selectRole(at index: Int) {
        guard index >= 0, index < roles.count else { return }
        selectedRole = roles[index]
        onDataUpdated?()
    }

    public func selectStatus(at index: Int) {
        guard index >= 0, index < statuses.count else { return }
        let newStatus = statuses[index]
        if selectedStatus != newStatus {
            selectedStatus = newStatus
            allRequests = []
        }
        loadRequests()
    }

    // MARK: - Filter Collection Helpers

    public func numberOfRoles() -> Int {
        return roles.count
    }

    public func roleTitle(at index: Int) -> String {
        guard index >= 0, index < roles.count else { return "" }
        return roles[index].rawValue
    }

    public func isRoleSelected(at index: Int) -> Bool {
        guard index >= 0, index < roles.count else { return false }
        return roles[index] == selectedRole
    }

    public func numberOfStatuses() -> Int {
        return statuses.count
    }

    public func statusTitle(at index: Int) -> String {
        guard index >= 0, index < statuses.count else { return "" }
        return statuses[index].rawValue
    }

    public func isStatusSelected(at index: Int) -> Bool {
        guard index >= 0, index < statuses.count else { return false }
        return statuses[index] == selectedStatus
    }

    // MARK: - Table Helpers

    private var filteredRequests: [RegularizationRequestItem] {
        return allRequests.filter { item in
            switch selectedTab {
            case .approvals:
                let matchesRole = item.assignedRole == nil || item.assignedRole == selectedRole
                return !item.isMyRequest && matchesRole
            case .myRequests:
                return item.isMyRequest && item.status == selectedStatus
            }
        }
    }

    public func pendingBadgeText() -> String {
        return "\(filteredRequests.count) \(selectedStatus.apiApprovalStatus)"
    }

    public func emptyStateMessage() -> String {
        return "No \(selectedStatus.apiApprovalStatus) regularization requests found."
    }

    public func numberOfRequests() -> Int {
        return filteredRequests.count
    }

    public func request(at indexPath: IndexPath) -> RegularizationRequestItem? {
        let items = filteredRequests
        guard indexPath.row >= 0, indexPath.row < items.count else { return nil }
        return items[indexPath.row]
    }

    public func shouldShowActionButtons(for item: RegularizationRequestItem) -> Bool {
        return selectedTab == .approvals && selectedStatus == .pending && item.status == .pending
    }

    // MARK: - Actions

    public func approveRequest(at indexPath: IndexPath) {
        processRequest(at: indexPath, action: .approve, remarks: "")
    }

    public func rejectRequest(at indexPath: IndexPath) {
        processRequest(at: indexPath, action: .reject, remarks: "")
    }

    public func processRequest(at indexPath: IndexPath, action: RegularizationApprovalAction, remarks: String) {
        guard !isLoading, let item = request(at: indexPath) else { return }

        guard let regularizationId = item.regularizationId else {
            onErrorOccurred?("Invalid Request", "Regularization ID is missing for this request.", false)
            return
        }

        let trimmedRemarks = remarks.trimmingCharacters(in: .whitespacesAndNewlines)
        let requestPayload = ProcessRegularizationRequest(regularizationId: regularizationId,action: action,remarks: trimmedRemarks)

        loadingMessage = action == .approve ? "Approving request..." : "Rejecting request..."
        isLoading = true

        regularizationService.processRegularization(request: requestPayload) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.isLoading = false

                switch result {
                case .success(let response):
                    if response.isBusinessSuccess {
                        let resolvedId = response.data?.regularizationId ?? regularizationId
                        self.allRequests.removeAll {
                            $0.id == item.id || $0.regularizationId == resolvedId
                           }

                        let defaultMessage = action == .approve
                            ? "\(item.employeeName)'s regularization request has been approved."
                            : "\(item.employeeName)'s regularization request has been rejected."
                        let message = response.resolvedMessage ?? defaultMessage
                        self.onActionFeedback?(action.feedbackTitle, message)
                        self.refreshPendingRegularizationsSilently()
                    } else {
                        let errorMessage = response.resolvedMessage ?? AppConstants.Strings.generalError
                        self.onErrorOccurred?("\(action.rawValue) Failed", errorMessage, false)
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
                        self.onErrorOccurred?("\(action.rawValue) Failed", error.localizedDescription, false)
                    }
                }
            }
        }
    }

    private func refreshPendingRegularizationsSilently() {
        let requestedStatus = selectedStatus
        regularizationService.getPendingRegularizations(approvalStatus: requestedStatus.apiApprovalStatus) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self = self, self.selectedStatus == requestedStatus else { return }
                if case .success(let response) = result, response.isBusinessSuccess {
                    let records = response.data ?? []
                    self.allRequests = records.map(Self.mapRecordToItem)
                }
            }
        }
    }

    public func viewDetails(at indexPath: IndexPath) {
        guard let item = request(at: indexPath) else { return }
        let detailItem = RequestDetailItem(
            id: item.id,
            requesterTitle: item.headerDisplayText,
            status: item.status,
            recordedTimeText: item.actualTimeRange,
            requestedTimeText: item.requestedTimeRange,
            reason: item.reason,
            steps: [
                RequestApprovalChainStep(
                    stepNumber: "1",
                    title: "Team Lead",
                    subtitle: subtitle(for: item.leadStep, role: "Team Lead", awaitingText: item.awaitingText),
                    state: item.leadStep
                ),
                RequestApprovalChainStep(
                    stepNumber: "2",
                    title: "Manager",
                    subtitle: subtitle(for: item.managerStep, role: "Manager", awaitingText: item.awaitingText),
                    state: item.managerStep
                ),
                RequestApprovalChainStep(
                    stepNumber: "3",
                    title: "HR",
                    subtitle: subtitle(for: item.hrStep, role: "HR", awaitingText: item.awaitingText),
                    state: item.hrStep
                )
            ]
        )
        onNavigateToDetails?(detailItem)
    }

    private func subtitle(for state: ApprovalStepState, role: String, awaitingText: String) -> String {
        switch state {
        case .completed:
            return "Approved"
        case .current:
            return awaitingText
        case .upcoming:
            return "Not yet reached"
        case .rejected:
            return "Rejected by \(role)"
        }
    }

    // MARK: - API Mapping Helpers

    private static func mapRecordToItem(_ record: PendingRegularizationRecord) -> RegularizationRequestItem {
        let idString = record.regularizationId.map { "REG-\($0)" } ?? UUID().uuidString
        let employeeName = record.employeeName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let empCode = record.empCode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let attendanceType = record.attendanceType?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let unitCode = record.unitCode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedReason = record.reason?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let reasonText = trimmedReason.isEmpty ? "--" : trimmedReason

        let attendanceDateText = formatAttendanceDate(record.attendanceDate)

        let existingCheckInTime = formatTimeOnly(record.existingCheckInTime)
        let existingCheckOutTime = formatTimeOnly(record.existingCheckOutTime)
        let actualTimeRange = formatTimeRange(checkInTime: existingCheckInTime,checkOutTime: existingCheckOutTime,emptyFallback: "--")
        let existingTimeDisplayText = "Existing: \(actualTimeRange)"

        let requestedInTime = formatTimeOnly(record.requestedCheckInTime)
        let requestedOutTime = formatTimeOnly(record.requestedCheckOutTime)
        let requestedTimeRange = formatTimeRange(checkInTime: requestedInTime,checkOutTime: requestedOutTime,emptyFallback: "--")
        let requestedInTimeDisplayText = "Request In: \(requestedInTime ?? "--")"
        let requestedOutTimeDisplayText = "Request Out: \(requestedOutTime ?? "--")"

        let rawStatus = record.approvalStatus?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let status = mapRegularizationStatus(rawStatus)
        let statusText = rawStatus.isEmpty ? status.rawValue : rawStatus

        let pendingLevel = record.pendingApprovalLevel
        let totalLevels = record.totalApprovalLevels
        let awaitingText = resolveAwaitingText(status: status,pendingLevel: pendingLevel,totalLevels: totalLevels)
        let steps = resolveSteps(status: status, pendingLevel: pendingLevel)

        return RegularizationRequestItem(
            id: idString,
            regularizationId: record.regularizationId,
            attendanceId: record.attendanceId,
            compId: record.compId,
            empCode: empCode,
            employeeName: employeeName,
            imageURL: record.image,
            attendanceDateText: attendanceDateText,
            attendanceType: attendanceType,
            unitCode: unitCode,
            actualTimeRange: actualTimeRange,
            existingTimeDisplayText: existingTimeDisplayText,
            requestedTimeRange: requestedTimeRange,
            requestedInTimeDisplayText: requestedInTimeDisplayText,
            requestedOutTimeDisplayText: requestedOutTimeDisplayText,
            reason: reasonText,
            assignedRole: nil,
            status: status,
            statusText: statusText,
            pendingApprovalLevel: pendingLevel,
            totalApprovalLevels: totalLevels,
            leadStep: steps.lead,
            managerStep: steps.manager,
            hrStep: steps.hr,
            awaitingText: awaitingText,
            isMyRequest: false
        )
    }

    private static func formatAttendanceDate(_ rawValue: String?) -> String {
        guard let date = parseServerDate(rawValue) else {
            return "Date: --"
        }
        let formattedDate = displayDateFormatter.string(from: date)
        let timeComponents = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        let hasNonZeroTime = (timeComponents.hour ?? 0) != 0
            || (timeComponents.minute ?? 0) != 0
            || (timeComponents.second ?? 0) != 0
        if hasNonZeroTime {
            return "Date: \(formattedDate) · \(displayTimeFormatter.string(from: date))"
        }
        return "Date: \(formattedDate)"
    }

    private static func formatTimeOnly(_ rawValue: String?) -> String? {
        guard let date = parseServerDate(rawValue) else { return nil }
        return displayTimeFormatter.string(from: date)
    }

    private static func formatTimeRange(checkInTime: String?,checkOutTime: String?,emptyFallback: String) -> String {
        switch (checkInTime, checkOutTime) {
        case (let inTime?, let outTime?):
            return "\(inTime) – \(outTime)"
        case (let inTime?, nil):
            return "\(inTime) – --"
        case (nil, let outTime?):
            return "-- – \(outTime)"
        case (nil, nil):
            return emptyFallback
        }
    }

    private static func parseServerDate(_ rawValue: String?) -> Date? {
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }

        // Strip variable-length fractional seconds (e.g. ".407", ".573") while preserving any timezone suffix.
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

    private static func mapRegularizationStatus(_ rawStatus: String) -> RegularizationStatus {
        switch rawStatus.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "approved":
            return .approved
        case "rejected", "declined":
            return .rejected
        default:
            return .pending
        }
    }

    private static func resolveAwaitingText(status: RegularizationStatus,pendingLevel: Int?,totalLevels: Int?) -> String {
        switch status {
        case .approved:
            return "Approved"
        case .rejected:
            return "Rejected"
        case .pending:
            if let level = pendingLevel, let total = totalLevels, total > 0 {
                return "Approval Level: \(level) of \(total)"
            }
            if let level = pendingLevel {
                return "Approval Level: \(level)"
            }
            return "Awaiting approval"
        }
    }

    private static func resolveSteps(status: RegularizationStatus,pendingLevel: Int?) -> (lead: ApprovalStepState, manager: ApprovalStepState, hr: ApprovalStepState) {
        switch status {
        case .approved:
            return (.completed, .completed, .completed)
        case .rejected:
            let level = pendingLevel ?? 1
            if level <= 1 {
                return (.rejected, .upcoming, .upcoming)
            } else if level == 2 {
                return (.completed, .rejected, .upcoming)
            } else {
                return (.completed, .completed, .rejected)
            }
        case .pending:
            let level = pendingLevel ?? 1
            if level <= 1 {
                return (.current, .upcoming, .upcoming)
            } else if level == 2 {
                return (.completed, .current, .upcoming)
            } else {
                return (.completed, .completed, .current)
            }
        }
    }
}
