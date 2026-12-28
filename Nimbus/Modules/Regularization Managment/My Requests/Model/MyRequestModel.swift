//
//  MyRequestModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import Foundation

// MARK: - My Request Item

public struct MyRequestItem {
    public let id: String
    public let requesterTitle: String
    public let loggedTimeText: String
    public let requestedTimeText: String
    public let reason: String
    public let status: RegularizationStatus
    public let statusText: String
    public let leadStep: ApprovalStepState
    public let managerStep: ApprovalStepState
    public let hrStep: ApprovalStepState
    public let ceoStep: ApprovalStepState
    public let awaitingText: String
    public let approvals: [MyRegularizationApprovalRecord]

    public init(
        id: String,
        requesterTitle: String,
        loggedTimeText: String,
        requestedTimeText: String,
        reason: String,
        status: RegularizationStatus,
        statusText: String? = nil,
        leadStep: ApprovalStepState,
        managerStep: ApprovalStepState,
        hrStep: ApprovalStepState,
        ceoStep: ApprovalStepState,
        awaitingText: String,
        approvals: [MyRegularizationApprovalRecord] = []
    ) {
        self.id = id
        self.requesterTitle = requesterTitle
        self.loggedTimeText = loggedTimeText
        self.requestedTimeText = requestedTimeText
        self.reason = reason
        self.status = status
        let trimmedStatus = statusText?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.statusText = (trimmedStatus?.isEmpty == false) ? trimmedStatus! : status.rawValue
        self.leadStep = leadStep
        self.managerStep = managerStep
        self.hrStep = hrStep
        self.ceoStep = ceoStep
        self.awaitingText = awaitingText
        self.approvals = approvals
    }

    public var requestedDisplayText: String {
        return "Requested: \(requestedTimeText)"
    }

    public var reasonDisplayText: String {
        return "Reason: \(reason)"
    }
}

// MARK: - Get My Regularization Requests Response

public struct MyRegularizationRequestsResponse: Codable, Equatable {
    public let success: Bool?
    public let status: Bool?
    public let code: Int?
    public let message: String?
    public let responseCode: String?
    public let responseMessage: String?
    public let data: [MyRegularizationRequestRecord]?

    public init(
        success: Bool? = nil,
        status: Bool? = nil,
        code: Int? = nil,
        message: String? = nil,
        responseCode: String? = nil,
        responseMessage: String? = nil,
        data: [MyRegularizationRequestRecord]? = nil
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
        data = try container.decodeIfPresent([MyRegularizationRequestRecord].self, forKey: .data)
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

public struct MyRegularizationRequestRecord: Codable, Equatable {
    public let regularizationId: Int?
    public let attendanceId: Int?
    public let compId: Int?
    public let empCode: String?
    public let attendanceDate: String?
    public let attendanceType: String?
    public let unitCode: String?
    public let existingCheckInTime: String?
    public let existingCheckOutTime: String?
    public let requestedCheckInTime: String?
    public let requestedCheckOutTime: String?
    public let reason: String?
    public let approvalStatus: String?
    public let currentApprovalLevel: Int?
    public let totalApprovalLevels: Int?
    public let createdDate: String?
    public let updatedDate: String?
    public let hasAttachment: Bool?
    public let approvals: [MyRegularizationApprovalRecord]?

    enum CodingKeys: String, CodingKey {
        case regularizationId
        case attendanceId
        case compId
        case empCode
        case attendanceDate
        case attendanceType
        case unitCode
        case existingCheckInTime
        case existingCheckOutTime
        case requestedCheckInTime
        case requestedCheckOutTime
        case reason
        case approvalStatus
        case currentApprovalLevel
        case totalApprovalLevels
        case createdDate
        case updatedDate
        case hasAttachment
        case approvals
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        regularizationId = container.decodeLossyInt(forKey: .regularizationId)
        attendanceId = container.decodeLossyInt(forKey: .attendanceId)
        compId = container.decodeLossyInt(forKey: .compId)
        empCode = container.decodeLossyString(forKey: .empCode)
        attendanceDate = try container.decodeIfPresent(String.self, forKey: .attendanceDate)
        attendanceType = try container.decodeIfPresent(String.self, forKey: .attendanceType)
        unitCode = container.decodeLossyString(forKey: .unitCode)
        existingCheckInTime = try container.decodeIfPresent(String.self, forKey: .existingCheckInTime)
        existingCheckOutTime = try container.decodeIfPresent(String.self, forKey: .existingCheckOutTime)
        requestedCheckInTime = try container.decodeIfPresent(String.self, forKey: .requestedCheckInTime)
        requestedCheckOutTime = try container.decodeIfPresent(String.self, forKey: .requestedCheckOutTime)
        reason = try container.decodeIfPresent(String.self, forKey: .reason)
        approvalStatus = try container.decodeIfPresent(String.self, forKey: .approvalStatus)
        currentApprovalLevel = container.decodeLossyInt(forKey: .currentApprovalLevel)
        totalApprovalLevels = container.decodeLossyInt(forKey: .totalApprovalLevels)
        createdDate = try container.decodeIfPresent(String.self, forKey: .createdDate)
        updatedDate = try container.decodeIfPresent(String.self, forKey: .updatedDate)
        hasAttachment = container.decodeLossyBool(forKey: .hasAttachment)
        approvals = try container.decodeIfPresent([MyRegularizationApprovalRecord].self, forKey: .approvals)
    }
}

public struct MyRegularizationApprovalRecord: Codable, Equatable {
    public let regularizationId: Int?
    public let approvalId: Int?
    public let levelNo: Int?
    public let approverEmpCode: String?
    public let approverName: String?
    public let designation: String?
    public let approverImage: String?
    public let approvalStatus: String?
    public let actionBy: String?
    public let actionDate: String?
    public let remarks: String?

    enum CodingKeys: String, CodingKey {
        case regularizationId
        case approvalId
        case levelNo
        case approverEmpCode
        case approverName
        case designation
        case approverImage
        case approvalStatus
        case actionBy
        case actionDate
        case remarks
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        regularizationId = container.decodeLossyInt(forKey: .regularizationId)
        approvalId = container.decodeLossyInt(forKey: .approvalId)
        levelNo = container.decodeLossyInt(forKey: .levelNo)
        approverEmpCode = container.decodeLossyString(forKey: .approverEmpCode)
        approverName = try container.decodeIfPresent(String.self, forKey: .approverName)
        designation = try container.decodeIfPresent(String.self, forKey: .designation)
        approverImage = try container.decodeIfPresent(String.self, forKey: .approverImage)
        approvalStatus = try container.decodeIfPresent(String.self, forKey: .approvalStatus)
        actionBy = container.decodeLossyString(forKey: .actionBy)
        actionDate = try container.decodeIfPresent(String.self, forKey: .actionDate)
        remarks = try container.decodeIfPresent(String.self, forKey: .remarks)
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
