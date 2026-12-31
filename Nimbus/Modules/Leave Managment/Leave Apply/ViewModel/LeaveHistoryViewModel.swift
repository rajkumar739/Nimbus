//
//  LeaveHistoryViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 30/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

protocol LeaveHistoryViewModelProtocol: AnyObject {
    var isLoading: Bool { get }
    var hasLoadedData: Bool { get }
    var isHistoryEmpty: Bool { get }
    var loadingMessage: String { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }

    func loadLeaveHistory(year: Int, unitCode: Int, status: String)
    func numberOfItems() -> Int
    func item(at indexPath: IndexPath) -> LeaveHistoryItem?
    func updateDefaultApprover(name: String?, imageURL: String?)
    func addHistoryItem(
        leaveType: String,
        durationText: String,
        appliedDateText: String?,
        reason: String?,
        status: LeaveHistoryStatus,
        attachment: LeaveHistoryAttachment?
    )
    func markCancelled(at indexPath: IndexPath)
}

extension LeaveHistoryViewModelProtocol {
    func loadLeaveHistory(year: Int = -1, unitCode: Int = -1, status: String = "All") {
        loadLeaveHistory(year: year, unitCode: unitCode, status: status)
    }
}

// MARK: - Concrete Implementation

final class LeaveHistoryViewModel: LeaveHistoryViewModelProtocol {

    // MARK: - Constants

    private enum Constants {
        static let loadingMessage = "Loading leave history..."
        static let fetchErrorTitle = "Unable to Load Leave History"
    }

    // MARK: - Formatters

    private static let gregorianCalendar = Calendar(identifier: .gregorian)

    private static let displayFullDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = gregorianCalendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "dd MMM yyyy"
        return formatter
    }()

    private static let displayDayMonthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = gregorianCalendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "dd MMM"
        return formatter
    }()

    private static let daysNumberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    private static let serverDateInputFormatters: [DateFormatter] = {
        let formats = [
            "dd-MM-yyyy",
            "yyyy-MM-dd",
            "yyyy-MM-dd'T'HH:mm:ssXXXXX",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss",
            "dd/MM/yyyy",
            "yyyy/MM/dd",
            "dd MMM yyyy"
        ]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.calendar = gregorianCalendar
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone.current
            formatter.dateFormat = format
            return formatter
        }
    }()

    // MARK: - Dependencies

    private let leaveService: LeaveServiceProtocol
    private let sessionManager: SessionManagerProtocol

    // MARK: - State

    private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    private(set) var hasLoadedData: Bool = false

    var isHistoryEmpty: Bool {
        return !isLoading && historyItems.isEmpty
    }

    let loadingMessage: String = Constants.loadingMessage

    private var defaultApproverName: String?
    private var defaultApproverImageURL: String?

    private var historyItems: [LeaveHistoryItem] = [] {
        didSet {
            onDataUpdated?()
        }
    }

    // MARK: - Bindings

    var onLoadingStateChanged: ((Bool) -> Void)?
    var onDataUpdated: (() -> Void)?
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)?

    // MARK: - Initialization

    init(
        leaveService: LeaveServiceProtocol = LeaveService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        self.leaveService = leaveService
        self.sessionManager = sessionManager
    }

    // MARK: - Data Loading

    func loadLeaveHistory(year: Int = -1, unitCode: Int = -1, status: String = "All") {
        guard !isLoading else { return }

        isLoading = true
        leaveService.getEmployeeLeaveHistory(year: year, unitCode: unitCode, status: status) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                self.handleResponse(response)

            case .failure(let error):
                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onErrorOccurred?(
                        AppConstants.Strings.sessionExpiredTitle,
                        error.localizedDescription,
                        true
                    )
                } else {
                    self.onErrorOccurred?(
                        Constants.fetchErrorTitle,
                        error.localizedDescription,
                        false
                    )
                }
            }
        }
    }

    private func handleResponse(_ response: EmployeeLeaveHistoryResponse) {
        guard response.isBusinessSuccess else {
            let message = response.resolvedMessage ?? AppConstants.Strings.generalError
            onErrorOccurred?(Constants.fetchErrorTitle, message, false)
            return
        }

        hasLoadedData = true
        let records = response.data ?? []
        historyItems = records.map { Self.mapRecordToItem($0) }
    }

    // MARK: - Collection / Table Helpers

    func numberOfItems() -> Int {
        return historyItems.count
    }

    func item(at indexPath: IndexPath) -> LeaveHistoryItem? {
        guard historyItems.indices.contains(indexPath.row) else { return nil }
        return historyItems[indexPath.row]
    }

    // MARK: - Local Optimistic Updates

    func updateDefaultApprover(name: String?, imageURL: String?) {
        defaultApproverName = LeaveApproverVisualHelper.cleanNonEmpty(name)
        defaultApproverImageURL = LeaveApproverVisualHelper.cleanNonEmpty(imageURL)

        guard defaultApproverName != nil || defaultApproverImageURL != nil else { return }

        var updatedItems = historyItems
        var didModifyAny = false

        for itemIndex in updatedItems.indices {
            var updatedApprovers = updatedItems[itemIndex].approvers
            var didChange = false

            for stepIndex in updatedApprovers.indices {
                let step = updatedApprovers[stepIndex]
                let matchesByName: Bool = {
                    guard let approverName = defaultApproverName else { return false }
                    return step.title.caseInsensitiveCompare(approverName) == .orderedSame
                }()
                let isPlaceholderApprover = step.title == "Reporting Manager"

                if matchesByName || isPlaceholderApprover {
                    let resolvedTitle = isPlaceholderApprover ? (defaultApproverName ?? step.title) : step.title
                    let resolvedImage = step.imageURL ?? defaultApproverImageURL
                    if resolvedTitle != step.title || resolvedImage != step.imageURL {
                        updatedApprovers[stepIndex] = LeaveApprovalStepItem(
                            stepNumber: step.stepNumber,
                            title: resolvedTitle,
                            imageURL: resolvedImage,
                            state: step.state,
                            subtitle: step.subtitle,
                            levelName: step.levelName,
                            statusText: step.statusText,
                            remark: step.remark,
                            actionDateText: step.actionDateText
                        )
                        didChange = true
                    }
                }
            }

            if didChange {
                updatedItems[itemIndex].approvers = updatedApprovers
                updatedItems[itemIndex].awaitingText = LeaveHistoryItem.defaultAwaitingText(
                    for: updatedItems[itemIndex].status,
                    approvers: updatedApprovers
                )
                didModifyAny = true
            }
        }

        if didModifyAny {
            historyItems = updatedItems
        }
    }

    func addHistoryItem(
        leaveType: String,
        durationText: String,
        appliedDateText: String?,
        reason: String?,
        status: LeaveHistoryStatus = .pending,
        attachment: LeaveHistoryAttachment? = nil
    ) {
        let resolvedAppliedDate: String
        if let cleaned = LeaveApproverVisualHelper.cleanNonEmpty(appliedDateText) {
            resolvedAppliedDate = cleaned
        } else {
            resolvedAppliedDate = Self.displayFullDateFormatter.string(from: Date())
        }

        let approverTitle = defaultApproverName ?? "Reporting Manager"
        let stepState: ApprovalStepState = {
            switch status {
            case .approved: return .completed
            case .rejected, .cancelled: return .rejected
            case .pending: return .current
            }
        }()

        let approverStep = LeaveApprovalStepItem(
            stepNumber: 1,
            title: approverTitle,
            imageURL: defaultApproverImageURL,
            state: stepState,
            subtitle: status == .pending ? "Pending approval" : status.title
        )

        let newItem = LeaveHistoryItem(
            leaveType: leaveType,
            durationText: durationText,
            appliedDateText: resolvedAppliedDate,
            reason: reason ?? "",
            status: status,
            statusText: status.title,
            approvers: [approverStep],
            attachment: attachment
        )

        historyItems.insert(newItem, at: 0)
    }

    func markCancelled(at indexPath: IndexPath) {
        guard historyItems.indices.contains(indexPath.row),
              historyItems[indexPath.row].canCancel else {
            return
        }
        historyItems[indexPath.row].status = .cancelled
        historyItems[indexPath.row].statusText = LeaveHistoryStatus.cancelled.title
        historyItems[indexPath.row].awaitingText = "Cancelled by you"
    }

    // MARK: - API Mapping Helpers

    static func mapRecordToItem(_ record: EmployeeLeaveHistoryRecord) -> LeaveHistoryItem {
        let idString = record.id.map { "LEAVE-\($0)" }
            ?? record.rowId.map { "LEAVE-ROW-\($0)" }
            ?? UUID().uuidString

        let requesterName = LeaveApproverVisualHelper.cleanNonEmpty(record.employeeName) ?? "You"
        let leaveType = LeaveApproverVisualHelper.cleanNonEmpty(record.leaveType) ?? "--"
        let durationText = formatDurationText(
            startDateRaw: record.startDate,
            endDateRaw: record.endDate,
            totalDays: record.totalLeaveApplied
        )
        let appliedDateText = formatAppliedDates(
            createdDateNewRaw: record.createdDateNew,
            createdDateRaw: record.createdDate
        )
        let reason = LeaveApproverVisualHelper.cleanNonEmpty(record.reason) ?? ""

        let statusResolution = resolveOverallStatus(
            approvalStatus: record.approvalStatus,
            applStatus: record.applStatus,
            cancelStatus: record.cancelStatus
        )

        let approvers = mapApprovalSteps(from: record.approvalHistory)

        let attachment: LeaveHistoryAttachment? = LeaveApproverVisualHelper
            .cleanNonEmpty(record.attachment)
            .map { .remoteURL(urlString: $0, fileName: nil) }

        let submittedDateText = formatOptionalDate(record.createdDateNew)
            ?? formatOptionalDate(record.createdDate)

        let requestedDatesText = formatDateList(record.requestedDates)
        let requestedLeaveDaysText = record.totalLeaveApplied.flatMap { formatDayNumber($0) }
        let approvedLeaveDaysText = record.approvedLeaveDays.flatMap { formatDayNumber($0) }

        return LeaveHistoryItem(
            id: idString,
            requesterName: requesterName,
            leaveType: leaveType,
            durationText: durationText,
            appliedDateText: appliedDateText,
            reason: reason,
            status: statusResolution.status,
            statusText: statusResolution.displayText,
            approvers: approvers,
            hasAttachment: attachment != nil,
            attachment: attachment,
            unitName: LeaveApproverVisualHelper.cleanNonEmpty(record.unitName),
            submittedDateText: submittedDateText,
            remark: LeaveApproverVisualHelper.cleanNonEmpty(record.remark),
            requestedDatesText: requestedDatesText,
            requestedLeaveDaysText: requestedLeaveDaysText,
            approvedLeaveDaysText: approvedLeaveDaysText,
            approvedDatesText: formatDateList(record.manager1ApprovedDates),
            rejectedDatesText: formatDateList(record.manager1RejectedDates),
            holidayDatesText: formatDateList(record.holidayDates),
            weekOffDatesText: formatDateList(record.weekOffDates)
        )
    }

    private static func mapApprovalSteps(from records: [LeaveApprovalHistoryRecord]?) -> [LeaveApprovalStepItem] {
        guard let records = records, !records.isEmpty else { return [] }

        let sortedRecords = records.enumerated().sorted { lhs, rhs in
            let leftLevel = lhs.element.approvalLevel ?? Int.max
            let rightLevel = rhs.element.approvalLevel ?? Int.max
            if leftLevel != rightLevel {
                return leftLevel < rightLevel
            }
            return lhs.offset < rhs.offset
        }.map { $0.element }

        return sortedRecords.enumerated().map { index, entry in
            let stepNumber = entry.approvalLevel ?? (index + 1)
            let levelName = LeaveApproverVisualHelper.cleanNonEmpty(entry.approvalLevelName)
            let approverName = LeaveApproverVisualHelper.cleanNonEmpty(entry.approverName)
            let title = approverName ?? levelName ?? "Level \(stepNumber)"
            let imageURL = LeaveApproverVisualHelper.cleanNonEmpty(entry.approverPhoto)
            let rawStepStatus = LeaveApproverVisualHelper.cleanNonEmpty(entry.approvalStatus)
            let state = mapApprovalStepState(rawStepStatus)
            let remark = LeaveApproverVisualHelper.cleanNonEmpty(entry.approvalRemark)
            let actionDateText = formatOptionalDate(entry.actionDate)

            let statusText = rawStepStatus ?? defaultStepStatusTitle(for: state)
            var subtitleParts: [String] = []
            if let levelName = levelName, approverName != nil {
                subtitleParts.append(levelName)
            }
            subtitleParts.append(statusText)
            if let actionDateText = actionDateText {
                subtitleParts.append(actionDateText)
            }
            if let remark = remark {
                subtitleParts.append(remark)
            }

            return LeaveApprovalStepItem(
                stepNumber: stepNumber,
                title: title,
                imageURL: imageURL,
                state: state,
                subtitle: subtitleParts.joined(separator: " · "),
                levelName: levelName,
                statusText: statusText,
                remark: remark,
                actionDateText: actionDateText
            )
        }
    }

    private static func resolveOverallStatus(
        approvalStatus: String?,
        applStatus: String?,
        cancelStatus: String?
    ) -> (status: LeaveHistoryStatus, displayText: String) {
        if let cleanedCancel = LeaveApproverVisualHelper.cleanNonEmpty(cancelStatus) {
            let normalizedCancel = cleanedCancel.lowercased()
            if normalizedCancel == "cancelled"
                || normalizedCancel == "canceled"
                || normalizedCancel == "approved"
                || normalizedCancel == "yes"
                || normalizedCancel == "true" {
                return (.cancelled, "Cancelled")
            }
        }

        let rawStatus = LeaveApproverVisualHelper.cleanNonEmpty(approvalStatus)
            ?? LeaveApproverVisualHelper.cleanNonEmpty(applStatus)

        guard let rawStatus = rawStatus else {
            return (.pending, LeaveHistoryStatus.pending.title)
        }

        let normalized = rawStatus.lowercased()
        if normalized.contains("cancel") {
            return (.cancelled, rawStatus)
        }
        if normalized == "approved" || normalized == "completed" {
            return (.approved, rawStatus)
        }
        if normalized == "rejected" || normalized == "declined" {
            return (.rejected, rawStatus)
        }
        return (.pending, rawStatus)
    }

    private static func mapApprovalStepState(_ rawStatus: String?) -> ApprovalStepState {
        guard let normalized = LeaveApproverVisualHelper.cleanNonEmpty(rawStatus)?.lowercased() else {
            return .upcoming
        }
        switch normalized {
        case "approved", "completed", "auto approved", "auto-approved":
            return .completed
        case "pending", "current", "in progress", "inprogress":
            return .current
        case "rejected", "declined", "cancelled", "canceled":
            return .rejected
        case "waiting", "upcoming", "queued":
            return .upcoming
        default:
            if normalized.contains("approve") {
                return .completed
            }
            if normalized.contains("reject") || normalized.contains("cancel") {
                return .rejected
            }
            if normalized.contains("pend") {
                return .current
            }
            return .upcoming
        }
    }

    private static func defaultStepStatusTitle(for state: ApprovalStepState) -> String {
        switch state {
        case .completed: return "Approved"
        case .current: return "Pending approval"
        case .upcoming: return "Waiting"
        case .rejected: return "Rejected"
        }
    }

    static func formatDurationText(
        startDateRaw: String?,
        endDateRaw: String?,
        totalDays: Double?
    ) -> String {
        let cleanedStart = LeaveApproverVisualHelper.cleanNonEmpty(startDateRaw)
        let cleanedEnd = LeaveApproverVisualHelper.cleanNonEmpty(endDateRaw)

        let startDate = parseServerDate(cleanedStart)
        let endDate = parseServerDate(cleanedEnd)

        let datePart: String
        switch (startDate, endDate) {
        case (let start?, let end?):
            if gregorianCalendar.isDate(start, inSameDayAs: end) {
                datePart = displayFullDateFormatter.string(from: start)
            } else if gregorianCalendar.component(.year, from: start) == gregorianCalendar.component(.year, from: end) {
                datePart = "\(displayDayMonthFormatter.string(from: start)) – \(displayFullDateFormatter.string(from: end))"
            } else {
                datePart = "\(displayFullDateFormatter.string(from: start)) – \(displayFullDateFormatter.string(from: end))"
            }
        case (let start?, nil):
            datePart = displayFullDateFormatter.string(from: start)
        case (nil, let end?):
            datePart = displayFullDateFormatter.string(from: end)
        case (nil, nil):
            switch (cleanedStart, cleanedEnd) {
            case (let start?, let end?) where start == end:
                datePart = start
            case (let start?, let end?):
                datePart = "\(start) – \(end)"
            case (let start?, nil):
                datePart = start
            case (nil, let end?):
                datePart = end
            case (nil, nil):
                datePart = "--"
            }
        }

        if let days = totalDays, days > 0, let formattedDays = formatDayNumber(days) {
            let unit = abs(days - 1.0) < 0.001 ? "day" : "days"
            return "\(datePart) · \(formattedDays) \(unit)"
        }
        return datePart
    }

    static func formatAppliedDates(
        createdDateNewRaw: String?,
        createdDateRaw: String?
    ) -> String {
        if let formattedCreatedNew = formatOptionalDate(createdDateNewRaw) {
            return formattedCreatedNew
        }
        if let formattedCreated = formatOptionalDate(createdDateRaw) {
            return formattedCreated
        }
        return ""
    }

    static func formatDateList(_ rawValue: String?) -> String? {
        guard let cleaned = LeaveApproverVisualHelper.cleanNonEmpty(rawValue) else {
            return nil
        }

        let tokens = cleaned
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !tokens.isEmpty else { return nil }

        let formattedTokens = tokens.map { token -> String in
            if let parsed = parseServerDate(token) {
                return displayFullDateFormatter.string(from: parsed)
            }
            return token
        }
        return formattedTokens.joined(separator: ", ")
    }

    static func formatOptionalDate(_ rawValue: String?) -> String? {
        guard let cleaned = LeaveApproverVisualHelper.cleanNonEmpty(rawValue) else {
            return nil
        }
        if let parsed = parseServerDate(cleaned) {
            return displayFullDateFormatter.string(from: parsed)
        }
        return cleaned
    }

    private static func formatDayNumber(_ days: Double) -> String? {
        guard days.isFinite else { return nil }
        return daysNumberFormatter.string(from: NSNumber(value: days))
    }

    static func parseServerDate(_ rawValue: String?) -> Date? {
        guard let cleaned = LeaveApproverVisualHelper.cleanNonEmpty(rawValue) else {
            return nil
        }

        let normalized = cleaned.replacingOccurrences(
            of: #"([0-9]{2}:[0-9]{2}:[0-9]{2})\.[0-9]+"#,
            with: "$1",
            options: .regularExpression
        )

        for formatter in serverDateInputFormatters {
            if let date = formatter.date(from: normalized) {
                return date
            }
        }
        return nil
    }
}
