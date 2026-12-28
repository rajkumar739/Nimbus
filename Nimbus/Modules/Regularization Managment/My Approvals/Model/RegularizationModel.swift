//
//  RegularizationModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 03/12/26.
//

import Foundation

// MARK: - Regularization Tab

public enum RegularizationTab: CaseIterable {
    case approvals
    case myRequests
}

// MARK: - Approver Role

public enum RegularizationRole: String, CaseIterable {
    case teamLead = "Team Lead"
    case manager = "Manager"
    case hr = "HR"
}

// MARK: - Regularization Status

public enum RegularizationStatus: String, CaseIterable {
    case pending = "Pending"
    case approved = "Approved"
    case rejected = "Rejected"

    public var apiApprovalStatus: String {
        return rawValue.lowercased()
    }
}

// MARK: - Approval Step State

public enum ApprovalStepState {
    case completed
    case current
    case upcoming
    case rejected
}

// MARK: - Regularization Request Item

public struct RegularizationRequestItem {
    public let id: String
    public let regularizationId: Int?
    public let attendanceId: Int?
    public let compId: Int?
    public let empCode: String
    public let employeeName: String
    public let imageURL: String?
    public let attendanceDateText: String
    public let attendanceType: String
    public let unitCode: String
    public let department: String
    public let designation: String
    public let isEscalated: Bool
    public let actualTimeRange: String
    public let existingTimeDisplayText: String
    public let requestedTimeRange: String
    public let requestedInTimeDisplayText: String
    public let requestedOutTimeDisplayText: String
    public let reason: String
    public let assignedRole: RegularizationRole?
    public var status: RegularizationStatus
    public var statusText: String
    public let pendingApprovalLevel: Int?
    public let totalApprovalLevels: Int?
    public var leadStep: ApprovalStepState
    public var managerStep: ApprovalStepState
    public var hrStep: ApprovalStepState
    public var awaitingText: String
    public let isMyRequest: Bool

    public init(
        id: String,
        regularizationId: Int? = nil,
        attendanceId: Int? = nil,
        compId: Int? = nil,
        empCode: String,
        employeeName: String,
        imageURL: String? = nil,
        attendanceDateText: String,
        attendanceType: String,
        unitCode: String = "",
        department: String = "",
        designation: String = "",
        isEscalated: Bool = false,
        actualTimeRange: String,
        existingTimeDisplayText: String,
        requestedTimeRange: String,
        requestedInTimeDisplayText: String,
        requestedOutTimeDisplayText: String,
        reason: String,
        assignedRole: RegularizationRole? = nil,
        status: RegularizationStatus,
        statusText: String? = nil,
        pendingApprovalLevel: Int? = nil,
        totalApprovalLevels: Int? = nil,
        leadStep: ApprovalStepState,
        managerStep: ApprovalStepState,
        hrStep: ApprovalStepState,
        awaitingText: String,
        isMyRequest: Bool = false
    ) {
        self.id = id
        self.regularizationId = regularizationId
        self.attendanceId = attendanceId
        self.compId = compId
        self.empCode = empCode
        self.employeeName = employeeName
        self.imageURL = imageURL
        self.attendanceDateText = attendanceDateText
        self.attendanceType = attendanceType
        self.unitCode = unitCode
        self.department = department
        self.designation = designation
        self.isEscalated = isEscalated
        self.actualTimeRange = actualTimeRange
        self.existingTimeDisplayText = existingTimeDisplayText
        self.requestedTimeRange = requestedTimeRange
        self.requestedInTimeDisplayText = requestedInTimeDisplayText
        self.requestedOutTimeDisplayText = requestedOutTimeDisplayText
        self.reason = reason
        self.assignedRole = assignedRole
        self.status = status
        let trimmedStatus = statusText?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.statusText = (trimmedStatus?.isEmpty == false) ? trimmedStatus! : status.rawValue
        self.pendingApprovalLevel = pendingApprovalLevel
        self.totalApprovalLevels = totalApprovalLevels
        self.leadStep = leadStep
        self.managerStep = managerStep
        self.hrStep = hrStep
        self.awaitingText = awaitingText
        self.isMyRequest = isMyRequest
    }

    public var headerDisplayText: String {
        let trimmedName = employeeName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCode = empCode.trimmingCharacters(in: .whitespacesAndNewlines)

        let base: String
        if !trimmedName.isEmpty && !trimmedCode.isEmpty {
            base = "\(trimmedName) - \(trimmedCode)"
        } else if !trimmedName.isEmpty {
            base = trimmedName
        } else if !trimmedCode.isEmpty {
            base = trimmedCode
        } else {
            base = "--"
        }

        return isEscalated ? "\(base) (escalated)" : base
    }

    public var attendanceTypeDisplayText: String {
        let trimmedType = attendanceType.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedType.isEmpty ? "Type: --" : "Attendance Type: \(trimmedType)"
    }

    public var reasonDisplayText: String {
        return "Reason: \(reason)"
    }
}

// MARK: - Get Pending Regularizations Response

public struct PendingRegularizationsResponse: Codable, Equatable {
    public let success: Bool?
    public let status: Bool?
    public let code: Int?
    public let message: String?
    public let responseCode: String?
    public let responseMessage: String?
    public let data: [PendingRegularizationRecord]?

    public init(
        success: Bool? = nil,
        status: Bool? = nil,
        code: Int? = nil,
        message: String? = nil,
        responseCode: String? = nil,
        responseMessage: String? = nil,
        data: [PendingRegularizationRecord]? = nil
    ) {
        self.success = success
        self.status = status
        self.code = code
        self.message = message
        self.responseCode = responseCode
        self.responseMessage = responseMessage
        self.data = data
    }

    enum CodingKeys: String, CodingKey {
        case success
        case status
        case code
        case message
        case responseCode
        case responseMessage
        case data
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = container.decodeLossyBool(forKey: .success)
        status = container.decodeLossyBool(forKey: .status)
        code = container.decodeLossyInt(forKey: .code)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        responseCode = container.decodeLossyString(forKey: .responseCode)
        responseMessage = try container.decodeIfPresent(String.self, forKey: .responseMessage)
        data = try container.decodeIfPresent([PendingRegularizationRecord].self, forKey: .data)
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

public struct PendingRegularizationRecord: Codable, Equatable {
    public let regularizationId: Int?
    public let attendanceId: Int?
    public let compId: Int?
    public let empCode: String?
    public let employeeName: String?
    public let image: String?
    public let attendanceDate: String?
    public let attendanceType: String?
    public let unitCode: String?
    public let existingCheckInTime: String?
    public let existingCheckOutTime: String?
    public let requestedCheckInTime: String?
    public let requestedCheckOutTime: String?
    public let reason: String?
    public let approvalStatus: String?
    public let pendingApprovalLevel: Int?
    public let totalApprovalLevels: Int?
    public let createdDate: String?

    enum CodingKeys: String, CodingKey {
        case regularizationId
        case attendanceId
        case compId
        case empCode
        case employeeName
        case image
        case attendanceDate
        case attendanceType
        case unitCode
        case existingCheckInTime
        case existingCheckOutTime
        case requestedCheckInTime
        case requestedCheckOutTime
        case reason
        case approvalStatus
        case pendingApprovalLevel
        case totalApprovalLevels
        case createdDate
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        regularizationId = container.decodeLossyInt(forKey: .regularizationId)
        attendanceId = container.decodeLossyInt(forKey: .attendanceId)
        compId = container.decodeLossyInt(forKey: .compId)
        empCode = container.decodeLossyString(forKey: .empCode)
        employeeName = try container.decodeIfPresent(String.self, forKey: .employeeName)
        image = try container.decodeIfPresent(String.self, forKey: .image)
        attendanceDate = try container.decodeIfPresent(String.self, forKey: .attendanceDate)
        attendanceType = try container.decodeIfPresent(String.self, forKey: .attendanceType)
        unitCode = container.decodeLossyString(forKey: .unitCode)
        existingCheckInTime = try container.decodeIfPresent(String.self, forKey: .existingCheckInTime)
        existingCheckOutTime = try container.decodeIfPresent(String.self, forKey: .existingCheckOutTime)
        requestedCheckInTime = try container.decodeIfPresent(String.self, forKey: .requestedCheckInTime)
        requestedCheckOutTime = try container.decodeIfPresent(String.self, forKey: .requestedCheckOutTime)
        reason = try container.decodeIfPresent(String.self, forKey: .reason)
        approvalStatus = try container.decodeIfPresent(String.self, forKey: .approvalStatus)
        pendingApprovalLevel = container.decodeLossyInt(forKey: .pendingApprovalLevel)
        totalApprovalLevels = container.decodeLossyInt(forKey: .totalApprovalLevels)
        createdDate = try container.decodeIfPresent(String.self, forKey: .createdDate)
    }
}

// MARK: - Process Regularization Action & Models

public enum RegularizationApprovalAction: String, Codable, Equatable {
    case approve = "Approve"
    case reject = "Reject"

    public var popupTitle: String {
        switch self {
        case .approve:
            return "Approve Request"
        case .reject:
            return "Reject Request"
        }
    }

    public var confirmButtonTitle: String {
        return rawValue
    }

    public var feedbackTitle: String {
        switch self {
        case .approve:
            return "Approved"
        case .reject:
            return "Rejected"
        }
    }
}

public struct ProcessRegularizationRequest: Codable, Equatable {
    public let regularizationId: Int
    public let action: String
    public let remarks: String

    public init(regularizationId: Int, action: RegularizationApprovalAction, remarks: String) {
        self.regularizationId = regularizationId
        self.action = action.rawValue
        self.remarks = remarks
    }
}

public struct ProcessRegularizationResponse: Codable, Equatable {
    public let success: Bool?
    public let status: Bool?
    public let code: Int?
    public let message: String?
    public let responseCode: String?
    public let responseMessage: String?
    public let data: ProcessRegularizationData?

    public init(
        success: Bool? = nil,
        status: Bool? = nil,
        code: Int? = nil,
        message: String? = nil,
        responseCode: String? = nil,
        responseMessage: String? = nil,
        data: ProcessRegularizationData? = nil
    ) {
        self.success = success
        self.status = status
        self.code = code
        self.message = message
        self.responseCode = responseCode
        self.responseMessage = responseMessage
        self.data = data
    }

    enum CodingKeys: String, CodingKey {
        case success
        case status
        case code
        case message
        case responseCode
        case responseMessage
        case data
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = container.decodeLossyBool(forKey: .success)
        status = container.decodeLossyBool(forKey: .status)
        code = container.decodeLossyInt(forKey: .code)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        responseCode = container.decodeLossyString(forKey: .responseCode)
        responseMessage = try container.decodeIfPresent(String.self, forKey: .responseMessage)
        data = try container.decodeIfPresent(ProcessRegularizationData.self, forKey: .data)
    }

    public var isBusinessSuccess: Bool {
        if success == false || status == false {
            return false
        }
        if let code = code, !(200...299).contains(code) {
            return false
        }
        if let dataStatus = data?.status, dataStatus == 0 {
            return false
        }
        return true
    }

    public var resolvedMessage: String? {
        let candidates = [data?.message, message, responseMessage]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}

public struct ProcessRegularizationData: Codable, Equatable {
    public let status: Int?
    public let message: String?
    public let regularizationId: Int?
    public let approvalStatus: String?
    public let currentApprovalLevel: Int?
    public let totalApprovalLevels: Int?

    enum CodingKeys: String, CodingKey {
        case status
        case message
        case regularizationId
        case approvalStatus
        case currentApprovalLevel
        case totalApprovalLevels
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = container.decodeLossyInt(forKey: .status)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        regularizationId = container.decodeLossyInt(forKey: .regularizationId)
        approvalStatus = try container.decodeIfPresent(String.self, forKey: .approvalStatus)
        currentApprovalLevel = container.decodeLossyInt(forKey: .currentApprovalLevel)
        totalApprovalLevels = container.decodeLossyInt(forKey: .totalApprovalLevels)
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
        return nil
    }

    func decodeLossyInt(forKey key: Key) -> Int? {
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return intValue
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            return Int(stringValue.trimmingCharacters(in: .whitespacesAndNewlines))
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
