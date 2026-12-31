//
//  LeaveHistoryModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 29/12/26.
//

import UIKit

// MARK: - Employee Leave History API Response

public struct EmployeeLeaveHistoryResponse: Codable, Equatable {
    public let success: Bool?
    public let status: Bool?
    public let message: String?
    public let responseMessage: String?
    public let code: Int?
    public let data: [EmployeeLeaveHistoryRecord]?

    public init(
        success: Bool? = nil,
        status: Bool? = nil,
        message: String? = nil,
        responseMessage: String? = nil,
        code: Int? = nil,
        data: [EmployeeLeaveHistoryRecord]? = nil
    ) {
        self.success = success
        self.status = status
        self.message = message
        self.responseMessage = responseMessage
        self.code = code
        self.data = data
    }

    enum CodingKeys: String, CodingKey {
        case success
        case status
        case message
        case responseMessage
        case code
        case data
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = container.decodeLossyBool(forKey: .success)
        status = container.decodeLossyBool(forKey: .status)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        responseMessage = try container.decodeIfPresent(String.self, forKey: .responseMessage)
        code = container.decodeLossyInt(forKey: .code)
        data = try container.decodeIfPresent([EmployeeLeaveHistoryRecord].self, forKey: .data)
    }

    public var isBusinessSuccess: Bool {
        if success == false || status == false {
            return false
        }
        if let code = code, !(200...299).contains(code) {
            return false
        }
        return true
    }

    public var resolvedMessage: String? {
        let candidates = [message, responseMessage]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}

public struct EmployeeLeaveHistoryRecord: Codable, Equatable {
    public let id: Int?
    public let rowId: Int?
    public let empCode: String?
    public let employeeName: String?
    public let employeeCategory: String?
    public let unitCode: String?
    public let unitName: String?
    public let leaveType: String?
    public let createdDateNew: String?
    public let startDate: String?
    public let endDate: String?
    public let totalLeaveApplied: Double?
    public let approvedLeaveDays: Double?
    public let requestedDates: String?
    public let holidayDates: String?
    public let weekOffDates: String?
    public let manager1ApprovedDates: String?
    public let manager1RejectedDates: String?
    public let reason: String?
    public let remark: String?
    public let attachment: String?
    public let createdDate: String?
    public let cancelStatus: String?
    public let applStatus: String?
    public let approvalStatus: String?
    public let manager1BalanceRestored: Bool?
    public let finalRejectionBalanceRestored: Bool?
    public let approvalHistory: [LeaveApprovalHistoryRecord]?

    public init(
        id: Int? = nil,
        rowId: Int? = nil,
        empCode: String? = nil,
        employeeName: String? = nil,
        employeeCategory: String? = nil,
        unitCode: String? = nil,
        unitName: String? = nil,
        leaveType: String? = nil,
        createdDateNew: String? = nil,
        startDate: String? = nil,
        endDate: String? = nil,
        totalLeaveApplied: Double? = nil,
        approvedLeaveDays: Double? = nil,
        requestedDates: String? = nil,
        holidayDates: String? = nil,
        weekOffDates: String? = nil,
        manager1ApprovedDates: String? = nil,
        manager1RejectedDates: String? = nil,
        reason: String? = nil,
        remark: String? = nil,
        attachment: String? = nil,
        createdDate: String? = nil,
        cancelStatus: String? = nil,
        applStatus: String? = nil,
        approvalStatus: String? = nil,
        manager1BalanceRestored: Bool? = nil,
        finalRejectionBalanceRestored: Bool? = nil,
        approvalHistory: [LeaveApprovalHistoryRecord]? = nil
    ) {
        self.id = id
        self.rowId = rowId
        self.empCode = empCode
        self.employeeName = employeeName
        self.employeeCategory = employeeCategory
        self.unitCode = unitCode
        self.unitName = unitName
        self.leaveType = leaveType
        self.createdDateNew = createdDateNew
        self.startDate = startDate
        self.endDate = endDate
        self.totalLeaveApplied = totalLeaveApplied
        self.approvedLeaveDays = approvedLeaveDays
        self.requestedDates = requestedDates
        self.holidayDates = holidayDates
        self.weekOffDates = weekOffDates
        self.manager1ApprovedDates = manager1ApprovedDates
        self.manager1RejectedDates = manager1RejectedDates
        self.reason = reason
        self.remark = remark
        self.attachment = attachment
        self.createdDate = createdDate
        self.cancelStatus = cancelStatus
        self.applStatus = applStatus
        self.approvalStatus = approvalStatus
        self.manager1BalanceRestored = manager1BalanceRestored
        self.finalRejectionBalanceRestored = finalRejectionBalanceRestored
        self.approvalHistory = approvalHistory
    }

    enum CodingKeys: String, CodingKey {
        case id
        case rowId
        case empCode
        case employeeName
        case employeeCategory
        case unitCode
        case unitName
        case leaveType
        case createdDateNew
        case startDate
        case endDate
        case totalLeaveApplied
        case approvedLeaveDays
        case requestedDates
        case holidayDates
        case weekOffDates
        case manager1ApprovedDates
        case manager1RejectedDates
        case reason
        case remark
        case attachment
        case createdDate
        case cancelStatus
        case applStatus
        case approvalStatus
        case manager1BalanceRestored
        case finalRejectionBalanceRestored
        case approvalHistory
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossyInt(forKey: .id)
        rowId = container.decodeLossyInt(forKey: .rowId)
        empCode = container.decodeLossyString(forKey: .empCode)
        employeeName = try container.decodeIfPresent(String.self, forKey: .employeeName)
        employeeCategory = try container.decodeIfPresent(String.self, forKey: .employeeCategory)
        unitCode = container.decodeLossyString(forKey: .unitCode)
        unitName = try container.decodeIfPresent(String.self, forKey: .unitName)
        leaveType = try container.decodeIfPresent(String.self, forKey: .leaveType)
        createdDateNew = try container.decodeIfPresent(String.self, forKey: .createdDateNew)
        startDate = try container.decodeIfPresent(String.self, forKey: .startDate)
        endDate = try container.decodeIfPresent(String.self, forKey: .endDate)
        totalLeaveApplied = container.decodeLossyDouble(forKey: .totalLeaveApplied)
        approvedLeaveDays = container.decodeLossyDouble(forKey: .approvedLeaveDays)
        requestedDates = try container.decodeIfPresent(String.self, forKey: .requestedDates)
        holidayDates = try container.decodeIfPresent(String.self, forKey: .holidayDates)
        weekOffDates = try container.decodeIfPresent(String.self, forKey: .weekOffDates)
        manager1ApprovedDates = try container.decodeIfPresent(String.self, forKey: .manager1ApprovedDates)
        manager1RejectedDates = try container.decodeIfPresent(String.self, forKey: .manager1RejectedDates)
        reason = try container.decodeIfPresent(String.self, forKey: .reason)
        remark = try container.decodeIfPresent(String.self, forKey: .remark)
        attachment = try container.decodeIfPresent(String.self, forKey: .attachment)
        createdDate = try container.decodeIfPresent(String.self, forKey: .createdDate)
        cancelStatus = container.decodeLossyString(forKey: .cancelStatus)
        applStatus = try container.decodeIfPresent(String.self, forKey: .applStatus)
        approvalStatus = try container.decodeIfPresent(String.self, forKey: .approvalStatus)
        manager1BalanceRestored = container.decodeLossyBool(forKey: .manager1BalanceRestored)
        finalRejectionBalanceRestored = container.decodeLossyBool(forKey: .finalRejectionBalanceRestored)
        approvalHistory = try container.decodeIfPresent([LeaveApprovalHistoryRecord].self, forKey: .approvalHistory)
    }
}

public struct LeaveApprovalHistoryRecord: Codable, Equatable {
    public let leaveId: Int?
    public let empCode: String?
    public let leaveType: String?
    public let approvalLevel: Int?
    public let approvalLevelName: String?
    public let approverId: String?
    public let approverName: String?
    public let approverPhoto: String?
    public let approvalStatus: String?
    public let approvalRemark: String?
    public let actionDate: String?
    public let notificationId: Int?
    public let notificationDate: String?

    public init(
        leaveId: Int? = nil,
        empCode: String? = nil,
        leaveType: String? = nil,
        approvalLevel: Int? = nil,
        approvalLevelName: String? = nil,
        approverId: String? = nil,
        approverName: String? = nil,
        approverPhoto: String? = nil,
        approvalStatus: String? = nil,
        approvalRemark: String? = nil,
        actionDate: String? = nil,
        notificationId: Int? = nil,
        notificationDate: String? = nil
    ) {
        self.leaveId = leaveId
        self.empCode = empCode
        self.leaveType = leaveType
        self.approvalLevel = approvalLevel
        self.approvalLevelName = approvalLevelName
        self.approverId = approverId
        self.approverName = approverName
        self.approverPhoto = approverPhoto
        self.approvalStatus = approvalStatus
        self.approvalRemark = approvalRemark
        self.actionDate = actionDate
        self.notificationId = notificationId
        self.notificationDate = notificationDate
    }

    enum CodingKeys: String, CodingKey {
        case leaveId
        case empCode
        case leaveType
        case approvalLevel
        case approvalLevelName
        case approverId
        case approverName
        case approverPhoto
        case approvalStatus
        case approvalRemark
        case actionDate
        case notificationId
        case notificationDate
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        leaveId = container.decodeLossyInt(forKey: .leaveId)
        empCode = container.decodeLossyString(forKey: .empCode)
        leaveType = try container.decodeIfPresent(String.self, forKey: .leaveType)
        approvalLevel = container.decodeLossyInt(forKey: .approvalLevel)
        approvalLevelName = try container.decodeIfPresent(String.self, forKey: .approvalLevelName)
        approverId = container.decodeLossyString(forKey: .approverId)
        approverName = try container.decodeIfPresent(String.self, forKey: .approverName)
        approverPhoto = try container.decodeIfPresent(String.self, forKey: .approverPhoto)
        approvalStatus = try container.decodeIfPresent(String.self, forKey: .approvalStatus)
        approvalRemark = try container.decodeIfPresent(String.self, forKey: .approvalRemark)
        actionDate = try container.decodeIfPresent(String.self, forKey: .actionDate)
        notificationId = container.decodeLossyInt(forKey: .notificationId)
        notificationDate = try container.decodeIfPresent(String.self, forKey: .notificationDate)
    }
}

// MARK: - Leave History Status

enum LeaveHistoryStatus: Equatable {
    case pending
    case approved
    case rejected
    case cancelled

    var title: String {
        switch self {
        case .pending: return "Pending"
        case .approved: return "Approved"
        case .rejected: return "Rejected"
        case .cancelled: return "Cancelled"
        }
    }

    var textColor: UIColor {
        switch self {
        case .pending:
            return AppColors.amberText
        case .approved:
            return AppColors.approvedGreen
        case .rejected:
            return AppColors.highText
        case .cancelled:
            return AppColors.textSecondary
        }
    }

    var backgroundColor: UIColor {
        switch self {
        case .pending:
            return AppColors.amberBackground
        case .approved:
            return AppColors.approveBackground
        case .rejected:
            return AppColors.highBackground
        case .cancelled:
            return AppColors.surfaceSecondary
        }
    }
}

// MARK: - Leave Approval Step Item

struct LeaveApprovalStepItem: Equatable {
    let stepNumber: Int
    let title: String
    let imageURL: String?
    let state: ApprovalStepState
    let subtitle: String?
    let levelName: String?
    let statusText: String?
    let remark: String?
    let actionDateText: String?

    init(
        stepNumber: Int,
        title: String,
        imageURL: String? = nil,
        state: ApprovalStepState,
        subtitle: String? = nil,
        levelName: String? = nil,
        statusText: String? = nil,
        remark: String? = nil,
        actionDateText: String? = nil
    ) {
        self.stepNumber = stepNumber
        self.title = title
        self.imageURL = imageURL
        self.state = state
        self.subtitle = subtitle
        self.levelName = levelName
        self.statusText = statusText
        self.remark = remark
        self.actionDateText = actionDateText
    }

    var defaultSubtitle: String {
        if let trimmed = subtitle?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty {
            return trimmed
        }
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
}

// MARK: - Leave History Attachment

enum LeaveHistoryAttachment: Equatable {
    case localFile(MultipartFormFile)
    case remoteURL(urlString: String, fileName: String?)

    var displayFileName: String {
        switch self {
        case .localFile(let file):
            return file.fileName
        case .remoteURL(let urlString, let fileName):
            if let fileName = fileName?.trimmingCharacters(in: .whitespacesAndNewlines), !fileName.isEmpty {
                return fileName
            }
            if let url = LeaveApproverVisualHelper.resolvedURL(from: urlString) {
                let lastComponent = url.lastPathComponent
                if !lastComponent.isEmpty {
                    return lastComponent
                }
            }
            return "Attachment"
        }
    }
}

// MARK: - Leave History Item

struct LeaveHistoryItem {
    let id: String
    let requesterName: String
    let leaveType: String
    let durationText: String
    let appliedDateText: String
    let reason: String
    var status: LeaveHistoryStatus
    var statusText: String
    var approvers: [LeaveApprovalStepItem]
    var awaitingText: String
    let hasAttachment: Bool
    let attachment: LeaveHistoryAttachment?
    let unitName: String?
    let submittedDateText: String?
    let remark: String?
    let requestedDatesText: String?
    let requestedLeaveDaysText: String?
    let approvedLeaveDaysText: String?
    let approvedDatesText: String?
    let rejectedDatesText: String?
    let holidayDatesText: String?
    let weekOffDatesText: String?
    let createdDateNew: String?

    init(
        id: String = UUID().uuidString,
        requesterName: String = "You",
        leaveType: String,
        durationText: String,
        appliedDateText: String = "",
        reason: String = "",
        status: LeaveHistoryStatus,
        statusText: String? = nil,
        approvers: [LeaveApprovalStepItem] = [],
        awaitingText: String? = nil,
        hasAttachment: Bool? = nil,
        attachment: LeaveHistoryAttachment? = nil,
        unitName: String? = nil,
        submittedDateText: String? = nil,
        remark: String? = nil,
        requestedDatesText: String? = nil,
        requestedLeaveDaysText: String? = nil,
        approvedLeaveDaysText: String? = nil,
        approvedDatesText: String? = nil,
        rejectedDatesText: String? = nil,
        holidayDatesText: String? = nil,
        weekOffDatesText: String? = nil,
        createdDateNew: String? = nil
        
    ) {
        self.id = id
        let trimmedRequester = requesterName.trimmingCharacters(in: .whitespacesAndNewlines)
        self.requesterName = trimmedRequester.isEmpty ? "You" : trimmedRequester
        self.leaveType = leaveType.trimmingCharacters(in: .whitespacesAndNewlines)
        self.durationText = durationText
        self.appliedDateText = appliedDateText.trimmingCharacters(in: .whitespacesAndNewlines)
        self.reason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        self.status = status
        let trimmedStatus = statusText?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.statusText = (trimmedStatus?.isEmpty == false) ? trimmedStatus! : status.title
        self.approvers = approvers
        self.attachment = attachment
        self.hasAttachment = hasAttachment ?? (attachment != nil)
        self.unitName = unitName
        self.submittedDateText = submittedDateText
        self.remark = remark
        self.requestedDatesText = requestedDatesText
        self.requestedLeaveDaysText = requestedLeaveDaysText
        self.approvedLeaveDaysText = approvedLeaveDaysText
        self.approvedDatesText = approvedDatesText
        self.rejectedDatesText = rejectedDatesText
        self.holidayDatesText = holidayDatesText
        self.weekOffDatesText = weekOffDatesText
        self.createdDateNew = createdDateNew

        if let awaitingText = awaitingText?.trimmingCharacters(in: .whitespacesAndNewlines),
           !awaitingText.isEmpty {
            self.awaitingText = awaitingText
        } else {
            self.awaitingText = Self.defaultAwaitingText(for: status, approvers: approvers)
        }
    }

    var leaveTypeDisplayText: String {
        return leaveType.isEmpty ? "--" : leaveType
    }

    var headerTitle: String {
        return leaveType.isEmpty ? requesterName : "\(requesterName) · \(leaveType)"
    }

    var appliedDisplayText: String {
        return appliedDateText.isEmpty ? "Applied: --" : "Applied: \(appliedDateText)"
    }

    var reasonDisplayText: String {
        return reason.isEmpty ? "Reason: --" : "Reason: \(reason)"
    }

    var canCancel: Bool {
        return status == .pending
    }

    static func defaultAwaitingText(
        for status: LeaveHistoryStatus,
        approvers: [LeaveApprovalStepItem]
    ) -> String {
        switch status {
        case .approved:
            return "Approved"
        case .cancelled:
            return "Cancelled by you"
        case .rejected:
            if let rejectedStep = approvers.first(where: { $0.state == .rejected }) {
                return "Rejected by \(rejectedStep.title)"
            }
            return "Rejected"
        case .pending:
            if let currentStep = approvers.first(where: { $0.state == .current }) {
                return "Awaiting \(currentStep.title)"
            }
            if let upcomingStep = approvers.first(where: { $0.state == .upcoming }) {
                return "Awaiting \(upcomingStep.title)"
            }
            return "Awaiting approval"
        }
    }
}

// MARK: - Approver Visual Helpers

enum LeaveApproverVisualHelper {

    static func cleanNonEmpty(_ rawValue: String?) -> String? {
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        let lowercased = trimmed.lowercased()
        if lowercased == "null" || lowercased == "<null>" || lowercased == "nil" || trimmed == "-" {
            return nil
        }
        return trimmed
    }

    static func resolvedURL(from rawValue: String?) -> URL? {
        guard let cleaned = cleanNonEmpty(rawValue) else { return nil }
        let normalizedPath = cleaned.replacingOccurrences(of: "\\", with: "/")
        let lowercased = normalizedPath.lowercased()

        let fullURLString: String
        if lowercased.hasPrefix("http://") || lowercased.hasPrefix("https://") {
            fullURLString = normalizedPath
        } else {
            let withoutTilde = normalizedPath.hasPrefix("~")
                ? String(normalizedPath.dropFirst())
                : normalizedPath
            let trimmedPath = withoutTilde.hasPrefix("/") ? withoutTilde : "/\(withoutTilde)"
            fullURLString = APIConstants.baseURL + trimmedPath
        }

        if let directURL = URL(string: fullURLString) {
            return directURL
        }
        if let encoded = fullURLString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            return URL(string: encoded)
        }
        return nil
    }

    static func resolvedURLString(from rawValue: String?) -> String? {
        return resolvedURL(from: rawValue)?.absoluteString
    }

    static func configureAvatarImageView(_ imageView: UIImageView?, from rawURL: String?) {
        guard let imageView = imageView else { return }
        let placeholderImage = makeAvatarPlaceholderImage()

        guard let cleaned = cleanNonEmpty(rawURL) else {
            imageView.cancelImageLoad()
            imageView.contentMode = .scaleAspectFill
            imageView.image = placeholderImage
            imageView.tintColor = AppColors.textSecondary
            return
        }

        if let base64Image = decodeBase64Image(from: cleaned) {
            imageView.cancelImageLoad()
            imageView.contentMode = .scaleAspectFill
            imageView.image = base64Image
            return
        }

        guard let resolvedURL = resolvedURLString(from: cleaned) else {
            imageView.cancelImageLoad()
            imageView.contentMode = .scaleAspectFill
            imageView.image = placeholderImage
            imageView.tintColor = AppColors.textSecondary
            return
        }

        imageView.contentMode = .scaleAspectFill
        imageView.tintColor = AppColors.textSecondary
        imageView.setImage(from: resolvedURL, placeholder: placeholderImage)
    }

    static func borderColor(for state: ApprovalStepState) -> UIColor {
        switch state {
        case .completed:
            return AppColors.approvedGreen
        case .current:
            return AppColors.royalBlue
        case .rejected:
            return AppColors.highText
        case .upcoming:
            return AppColors.border
        }
    }

    static func applyBadgeAndLine(
        for state: ApprovalStepState,
        badgeView: UIImageView?,
        connectorView: UIView?
    ) {
        switch state {
        case .completed:
            badgeView?.isHidden = false
            badgeView?.image = UIImage(systemName: "checkmark.circle.fill")
            badgeView?.tintColor = AppColors.approvedGreen
            connectorView?.backgroundColor = AppColors.approvedGreen
        case .current:
            badgeView?.isHidden = false
            badgeView?.image = UIImage(systemName: "clock.fill")
            badgeView?.tintColor = AppColors.royalBlue
            connectorView?.backgroundColor = AppColors.border
        case .rejected:
            badgeView?.isHidden = false
            badgeView?.image = UIImage(systemName: "xmark.circle.fill")
            badgeView?.tintColor = AppColors.highText
            connectorView?.backgroundColor = AppColors.border
        case .upcoming:
            badgeView?.isHidden = true
            connectorView?.backgroundColor = AppColors.border
        }
    }

    private static func makeAvatarPlaceholderImage() -> UIImage? {
        let canvasSize = CGSize(width: 40, height: 40)
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
        guard let symbol = UIImage(systemName: "person.fill", withConfiguration: symbolConfig)
            ?? UIImage(systemName: "person.fill") else {
            return nil
        }

        let renderer = UIGraphicsImageRenderer(size: canvasSize)
        let rendered = renderer.image { _ in
            let maxDimension: CGFloat = 18
            let scale = min(maxDimension / max(symbol.size.width, 1), maxDimension / max(symbol.size.height, 1))
            let drawSize = CGSize(width: symbol.size.width * scale, height: symbol.size.height * scale)
            let drawOrigin = CGPoint(
                x: (canvasSize.width - drawSize.width) / 2,
                y: (canvasSize.height - drawSize.height) / 2
            )
            symbol.draw(in: CGRect(origin: drawOrigin, size: drawSize))
        }
        return rendered.withRenderingMode(.alwaysTemplate)
    }

    private static func decodeBase64Image(from rawValue: String) -> UIImage? {
        let lowercased = rawValue.lowercased()
        if lowercased.hasPrefix("http://") || lowercased.hasPrefix("https://") {
            return nil
        }
        let cleaned: String
        if let commaIndex = rawValue.firstIndex(of: ","),
           rawValue[..<commaIndex].lowercased().contains("base64") {
            cleaned = String(rawValue[rawValue.index(after: commaIndex)...])
        } else {
            cleaned = rawValue
        }
        guard cleaned.count > 64,
              let data = Data(base64Encoded: cleaned, options: .ignoreUnknownCharacters),
              let image = UIImage(data: data) else {
            return nil
        }
        return image
    }
}

// MARK: - Lossy Decoding Helpers

private extension KeyedDecodingContainer {
    func decodeLossyString(forKey key: Key) -> String? {
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            return stringValue
        }
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return String(intValue)
        }
        if let doubleValue = try? decodeIfPresent(Double.self, forKey: key) {
            return String(doubleValue)
        }
        return nil
    }

    func decodeLossyInt(forKey key: Key) -> Int? {
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return intValue
        }
        if let doubleValue = try? decodeIfPresent(Double.self, forKey: key) {
            return Int(doubleValue)
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            return Int(stringValue.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }

    func decodeLossyDouble(forKey key: Key) -> Double? {
        if let doubleValue = try? decodeIfPresent(Double.self, forKey: key) {
            return doubleValue
        }
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return Double(intValue)
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            return Double(stringValue.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }

    func decodeLossyBool(forKey key: Key) -> Bool? {
        if let boolValue = try? decodeIfPresent(Bool.self, forKey: key) {
            return boolValue
        }
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return intValue != 0
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            switch stringValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "true", "1", "yes":
                return true
            case "false", "0", "no":
                return false
            default:
                return nil
            }
        }
        return nil
    }
}
