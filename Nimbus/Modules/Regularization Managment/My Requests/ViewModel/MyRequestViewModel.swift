//
//  MyRequestViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public protocol MyRequestViewModelProtocol: AnyObject {
    var isLoading: Bool { get }
    var isRequestsEmpty: Bool { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onActionFeedback: ((String, String) -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }
    var onNavigateToDetails: ((RequestDetailItem) -> Void)? { get set }
    var onNavigateToNewRequest: (() -> Void)? { get set }

    func loadRequests()
    func monthlyCountBadgeText() -> String
    func numberOfRequests() -> Int
    func request(at indexPath: IndexPath) -> MyRequestItem?
    func viewDetails(at indexPath: IndexPath)
    func createNewRequest()
    func addRequest(from formData: NewRegularizationFormData)
}

// MARK: - Concrete Implementation

public final class MyRequestViewModel: MyRequestViewModelProtocol {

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

    // MARK: - State

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public var isRequestsEmpty: Bool {
        return !isLoading && requests.isEmpty
    }

    private var requests: [MyRequestItem] = [] {
        didSet {
            onDataUpdated?()
        }
    }

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onActionFeedback: ((String, String) -> Void)?
    public var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)?
    public var onNavigateToDetails: ((RequestDetailItem) -> Void)?
    public var onNavigateToNewRequest: (() -> Void)?

    // MARK: - Initialization

    public init(
        regularizationService: RegularizationServiceProtocol = RegularizationService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        self.regularizationService = regularizationService
        self.sessionManager = sessionManager
    }

    // MARK: - Data Loading

    public func loadRequests() {
        guard !isLoading else { return }

        isLoading = true
        regularizationService.getMyRegularizationRequests { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                if response.isBusinessSuccess {
                    let records = response.data ?? []
                    self.requests = records.map(Self.mapRecordToItem)
                } else {
                    self.requests = []
                    let message = response.resolvedMessage ?? AppConstants.Strings.generalError
                    self.onErrorOccurred?("Unable to Load Requests", message, false)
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
                    self.onErrorOccurred?("Unable to Load Requests", error.localizedDescription, false)
                }
            }
        }
    }

    // MARK: - Display Helpers

    public func monthlyCountBadgeText() -> String {
        return "\(requests.count) this month"
    }

    public func numberOfRequests() -> Int {
        return requests.count
    }

    public func request(at indexPath: IndexPath) -> MyRequestItem? {
        guard indexPath.row >= 0, indexPath.row < requests.count else { return nil }
        return requests[indexPath.row]
    }

    // MARK: - Actions

    public func viewDetails(at indexPath: IndexPath) {
        guard let item = request(at: indexPath) else { return }
        let steps: [RequestApprovalChainStep]

        if !item.approvals.isEmpty {
            let sortedApprovals = item.approvals.sorted { ($0.levelNo ?? 0) < ($1.levelNo ?? 0) }
            steps = sortedApprovals.enumerated().map { index, approval in
                let stepNumber = String(approval.levelNo ?? (index + 1))
                let approverName = approval.approverName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let designation = approval.designation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                let titleParts = [designation, approverName].filter { !$0.isEmpty }
                let title = titleParts.isEmpty ? "Level \(stepNumber) Approver" : titleParts.joined(separator: " · ")

                let state = Self.mapApprovalStepState(approval.approvalStatus)
                let statusText = approval.approvalStatus?.trimmingCharacters(in: .whitespacesAndNewlines)
                let remarks = approval.remarks?.trimmingCharacters(in: .whitespacesAndNewlines)

                let subtitleText: String
                if let remarks = remarks, !remarks.isEmpty {
                    subtitleText = "\(statusText ?? Self.defaultSubtitle(for: state)) · \(remarks)"
                } else if let statusText = statusText, !statusText.isEmpty {
                    subtitleText = statusText
                } else {
                    subtitleText = Self.defaultSubtitle(for: state)
                }

                return RequestApprovalChainStep(stepNumber: stepNumber,title: title,subtitle: subtitleText,state: state)
            }
        } else {
            steps = [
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
                ),
                RequestApprovalChainStep(
                    stepNumber: "4",
                    title: "CEO",
                    subtitle: item.ceoStep == .upcoming ? "Only if escalated" : subtitle(for: item.ceoStep, role: "CEO", awaitingText: item.awaitingText),
                    state: item.ceoStep
                )
            ]
        }

        let detailItem = RequestDetailItem(
            id: item.id,
            requesterTitle: item.requesterTitle,
            status: item.status,
            recordedTimeText: item.loggedTimeText,
            requestedTimeText: item.requestedTimeText,
            reason: item.reason,
            steps: steps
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

    public func createNewRequest() {
        onNavigateToNewRequest?()
    }

    public func addRequest(from formData: NewRegularizationFormData) {
        let datePrefix = formData.attendanceDate.trimmingCharacters(in: .whitespacesAndNewlines)
        let loggedText = datePrefix.isEmpty ? "Not recorded" : "\(datePrefix) · Not recorded"
        let requestedRange = "\(formData.inTime) – \(formData.outTime)"
        let requestedText = datePrefix.isEmpty ? requestedRange : "\(datePrefix) · \(requestedRange)"

        let typeText = formData.attendanceType.trimmingCharacters(in: .whitespacesAndNewlines)
        let requesterTitle = typeText.isEmpty ? "You" : "You · \(typeText)"

        let newItem = MyRequestItem(
            id: "MYREG-\(requests.count + 101)",
            requesterTitle: requesterTitle,
            loggedTimeText: loggedText,
            requestedTimeText: requestedText,
            reason: formData.reason,
            status: .pending,
            leadStep: .current,
            managerStep: .upcoming,
            hrStep: .upcoming,
            ceoStep: .upcoming,
            awaitingText: "Awaiting approval"
        )
        requests.insert(newItem, at: 0)
    }

    // MARK: - API Mapping Helpers

    private static func mapRecordToItem(_ record: MyRegularizationRequestRecord) -> MyRequestItem {
        let idString = record.regularizationId.map { "REG-\($0)" } ?? UUID().uuidString

        let attendanceType = record.attendanceType?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let requesterTitle = attendanceType.isEmpty ? "You" : "You · \(attendanceType)"

        let fallbackAttendanceDate = parseServerDate(record.attendanceDate)

        let existingTimeText = formatDateTimeRange(
            checkInRaw: record.existingCheckInTime,
            checkOutRaw: record.existingCheckOutTime,
            fallbackDate: fallbackAttendanceDate,
            emptyTimeFallback: "Not recorded"
        )

        let requestedTimeText = formatDateTimeRange(
            checkInRaw: record.requestedCheckInTime,
            checkOutRaw: record.requestedCheckOutTime,
            fallbackDate: fallbackAttendanceDate,
            emptyTimeFallback: "--"
        )

        let rawStatus = record.approvalStatus?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let status = mapRegularizationStatus(rawStatus)
        let statusText = rawStatus.isEmpty ? status.rawValue : rawStatus

        let trimmedReason = record.reason?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let reasonText = trimmedReason.isEmpty ? "--" : trimmedReason

        let sortedApprovals = (record.approvals ?? []).sorted { ($0.levelNo ?? 0) < ($1.levelNo ?? 0) }
        let leadStep = stepState(forLevel: 1, in: sortedApprovals, overallStatus: status)
        let managerStep = stepState(forLevel: 2, in: sortedApprovals, overallStatus: status)
        let hrStep = stepState(forLevel: 3, in: sortedApprovals, overallStatus: status)
        let ceoStep = stepState(forLevel: 4, in: sortedApprovals, overallStatus: status)

        let awaitingText = resolveAwaitingText(
            overallStatus: status,
            currentLevel: record.currentApprovalLevel,
            approvals: sortedApprovals
        )

        return MyRequestItem(
            id: idString,
            requesterTitle: requesterTitle,
            loggedTimeText: existingTimeText,
            requestedTimeText: requestedTimeText,
            reason: reasonText,
            status: status,
            statusText: statusText,
            leadStep: leadStep,
            managerStep: managerStep,
            hrStep: hrStep,
            ceoStep: ceoStep,
            awaitingText: awaitingText,
            approvals: sortedApprovals
        )
    }

    private static func formatDateTimeRange(
        checkInRaw: String?,
        checkOutRaw: String?,
        fallbackDate: Date?,
        emptyTimeFallback: String
    ) -> String {
        let checkInDate = parseServerDate(checkInRaw)
        let checkOutDate = parseServerDate(checkOutRaw)

        let displayDateSource = checkInDate ?? checkOutDate ?? fallbackDate
        let dateString = displayDateSource.map { displayDateFormatter.string(from: $0) }

        let timeRange: String
        switch (checkInDate, checkOutDate) {
        case (let inDate?, let outDate?):
            timeRange = "\(displayTimeFormatter.string(from: inDate)) – \(displayTimeFormatter.string(from: outDate))"
        case (let inDate?, nil):
            timeRange = "\(displayTimeFormatter.string(from: inDate)) – --"
        case (nil, let outDate?):
            timeRange = "-- – \(displayTimeFormatter.string(from: outDate))"
        case (nil, nil):
            timeRange = emptyTimeFallback
        }

        if let dateString = dateString {
            return "\(dateString) · \(timeRange)"
        }
        return timeRange
    }

    private static func parseServerDate(_ rawValue: String?) -> Date? {
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }

        // Strip variable-length fractional seconds (e.g. ".35", ".003") while preserving any timezone suffix.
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

    private static func mapApprovalStepState(_ rawStatus: String?) -> ApprovalStepState {
        switch rawStatus?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? "" {
        case "approved", "completed":
            return .completed
        case "pending", "current", "inprogress", "in progress":
            return .current
        case "rejected", "declined":
            return .rejected
        default:
            return .upcoming
        }
    }

    private static func defaultSubtitle(for state: ApprovalStepState) -> String {
        switch state {
        case .completed:
            return "Approved"
        case .current:
            return "Pending approval"
        case .upcoming:
            return "Waiting"
        case .rejected:
            return "Rejected"
        }
    }

    private static func stepState(
        forLevel level: Int,
        in approvals: [MyRegularizationApprovalRecord],
        overallStatus: RegularizationStatus
    ) -> ApprovalStepState {
        if let match = approvals.first(where: { $0.levelNo == level }) {
            return mapApprovalStepState(match.approvalStatus)
        }
        if approvals.isEmpty {
            switch overallStatus {
            case .approved:
                return level == 1 ? .completed : .upcoming
            case .rejected:
                return level == 1 ? .rejected : .upcoming
            case .pending:
                return level == 1 ? .current : .upcoming
            }
        }
        return .upcoming
    }

    private static func resolveAwaitingText(
        overallStatus: RegularizationStatus,
        currentLevel: Int?,
        approvals: [MyRegularizationApprovalRecord]
    ) -> String {
        if overallStatus == .approved {
            return "Approved"
        }

        if let rejected = approvals.first(where: { mapApprovalStepState($0.approvalStatus) == .rejected }) {
            let name = rejected.approverName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let designation = rejected.designation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !name.isEmpty {
                return "Rejected by \(name)"
            }
            if !designation.isEmpty {
                return "Rejected by \(designation)"
            }
            return "Rejected"
        }

        let currentApproval = approvals.first(where: { mapApprovalStepState($0.approvalStatus) == .current })
            ?? approvals.first(where: { $0.levelNo == currentLevel })

        if let currentApproval = currentApproval {
            let name = currentApproval.approverName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let designation = currentApproval.designation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !name.isEmpty && !designation.isEmpty {
                return "Awaiting \(name) (\(designation))"
            }
            if !name.isEmpty {
                return "Awaiting \(name)"
            }
            if !designation.isEmpty {
                return "Awaiting \(designation) approval"
            }
        }

        return overallStatus == .rejected ? "Rejected" : "Awaiting approval"
    }
}
