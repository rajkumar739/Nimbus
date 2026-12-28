//
//  AttendanceModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation
import UIKit

// MARK: - Attendance Status & History Item (UI Models)

public enum AttendanceStatus: String, Equatable {
    case present = "Present"
    case holiday = "Holiday"
    case leave = "Leave"
    case absent = "Absent"
    case halfDay = "Half-day"
    case weekOff = "Week Off"
    case other = ""

    public init(apiValue: String?) {
        let normalized = (apiValue ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")

        switch normalized {
        case "present", "p":
            self = .present
        case "holiday", "hoilday", "h":
            self = .holiday
        case "leave", "l":
            self = .leave
        case "absent", "a":
            self = .absent
        case "halfday", "hd":
            self = .halfDay
        case "weekoff", "weeklyoff", "wo":
            self = .weekOff
        default:
            self = .other
        }
    }

    public var badgeCode: String? {
        switch self {
        case .present:
            return "P"
        case .holiday:
            return "H"
        case .leave:
            return "L"
        case .absent:
            return "A"
        case .halfDay:
            return "HD"
        case .weekOff:
            return "WO"
        case .other:
            return nil
        }
    }

    public var textColor: UIColor {
        switch self {
        case .present:
            return AppColors.approvedGreen
        case .holiday:
            return AppColors.tealAccent
        case .leave:
            return UIColor(red: 0.85, green: 0.45, blue: 0.10, alpha: 1.0)
        case .absent:
            return AppColors.highText
        case .halfDay:
            return AppColors.royalBlue
        case .weekOff:
            return AppColors.textSecondary
        case .other:
            return AppColors.royalBlue
        }
    }

    public var backgroundColor: UIColor {
        switch self {
        case .present:
            return AppColors.approveBackground
        case .holiday:
            return AppColors.tealTint
        case .leave:
            return UIColor(red: 1.0, green: 0.95, blue: 0.88, alpha: 1.0)
        case .absent:
            return AppColors.highBackground
        case .halfDay:
            return AppColors.textBackground
        case .weekOff:
            return AppColors.surfaceSecondary
        case .other:
            return AppColors.textBackground
        }
    }
}

public struct AttendanceHistoryItem: Equatable {
    public let dayKey: String
    public let date: String
    public let attendanceDateText: String
    public let timeRange: String
    public let checkInTimeText: String
    public let checkInLocation: String
    public let checkOutTimeText: String
    public let checkOutLocation: String
    public let totalWorkingMinutes: Int?
    public let status: AttendanceStatus
    public let statusText: String
    public let isRegularized: Bool

    public var totalWorkingTimeText: String {
        guard let totalMinutes = totalWorkingMinutes, totalMinutes >= 0 else {
            return "--"
        }
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return String(format: "%02dh %02dm", hours, minutes)
    }

    public init(
        dayKey: String = "",
        date: String,
        attendanceDateText: String? = nil,
        timeRange: String,
        checkInTimeText: String = "--:--",
        checkInLocation: String? = nil,
        checkOutTimeText: String = "--:--",
        checkOutLocation: String? = nil,
        totalWorkingMinutes: Int? = nil,
        status: AttendanceStatus,
        statusText: String? = nil,
        isRegularized: Bool = false
    ) {
        self.dayKey = dayKey
        self.date = date

        let trimmedAttendanceDate = attendanceDateText?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.attendanceDateText = (trimmedAttendanceDate?.isEmpty == false) ? trimmedAttendanceDate! : date

        self.timeRange = timeRange
        self.checkInTimeText = checkInTimeText

        let trimmedCheckInLoc = checkInLocation?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.checkInLocation = (trimmedCheckInLoc?.isEmpty == false) ? trimmedCheckInLoc! : "--"

        self.checkOutTimeText = checkOutTimeText

        let trimmedCheckOutLoc = checkOutLocation?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.checkOutLocation = (trimmedCheckOutLoc?.isEmpty == false) ? trimmedCheckOutLoc! : "--"

        self.totalWorkingMinutes = totalWorkingMinutes
        self.status = status
        let trimmedStatus = statusText?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let trimmedStatus = trimmedStatus, !trimmedStatus.isEmpty {
            self.statusText = trimmedStatus
        } else {
            self.statusText = status.rawValue.isEmpty ? "--" : status.rawValue
        }
        self.isRegularized = isRegularized
    }
}

// MARK: - Attendance Mode

public enum AttendanceMode: String, Codable, Equatable, CaseIterable {
    case office = "OFFICE"
    case outdoor = "OUTDOOR"
    case wfh = "WFH"

    public var displayName: String {
        switch self {
        case .office:
            return "Office Attendance"
        case .outdoor:
            return "Outdoor Attendance"
        case .wfh:
            return "Work From Home Attendance"
        }
    }

    public var modePillText: String {
        return "Mode: \(rawValue)"
    }

    public var headerTitleText: String {
        switch self {
        case .office:
            return "Attendance"
        case .outdoor:
            return "Marking attendance for outdoor duty"
        case .wfh:
            return "Working from home? Mark your attendance below."
        }
    }

    public var apiAttendanceType: String {
        switch self {
        case .office:
            return "Office"
        case .outdoor:
            return "Outdoor"
        case .wfh:
            return "WorkFromHome"
        }
    }
}

// MARK: - Check-In Request

public struct CheckInRequest: Codable, Equatable {
    public let unitCode: String?
    public let attendanceType: String
    public let latitude: Double
    public let longitude: Double
    public let location: String

    public init(
        unitCode: String? = nil,
        attendanceType: String = AttendanceMode.office.apiAttendanceType,
        latitude: Double,
        longitude: Double,
        location: String
    ) {
        self.unitCode = unitCode
        self.attendanceType = attendanceType
        self.latitude = latitude
        self.longitude = longitude
        self.location = location
    }
}

// MARK: - Check-Out Request

public struct CheckOutRequest: Equatable {
    public let latitude: Double
    public let longitude: Double
    public let location: String

    public init(
        latitude: Double,
        longitude: Double,
        location: String
    ) {
        self.latitude = latitude
        self.longitude = longitude
        self.location = location
    }
}

// MARK: - Check-In / Check-Out Response

public typealias CheckOutResponse = CheckInResponse

public struct CheckInResponse: Codable, Equatable {
    public let success: Bool?
    public let status: Bool?
    public let code: Int?
    public let message: String?
    public let responseCode: String?
    public let responseMessage: String?

    public init(
        success: Bool? = nil,
        status: Bool? = nil,
        code: Int? = nil,
        message: String? = nil,
        responseCode: String? = nil,
        responseMessage: String? = nil
    ) {
        self.success = success
        self.status = status
        self.code = code
        self.message = message
        self.responseCode = responseCode
        self.responseMessage = responseMessage
    }

    enum CodingKeys: String, CodingKey {
        case success
        case status
        case code
        case message
        case responseCode
        case responseMessage
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = container.decodeLossyBool(forKey: .success)
        status = container.decodeLossyBool(forKey: .status)
        code = container.decodeLossyInt(forKey: .code)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        responseCode = container.decodeLossyString(forKey: .responseCode)
        responseMessage = try container.decodeIfPresent(String.self, forKey: .responseMessage)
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

// MARK: - Get Attendance Status Response

public struct AttendanceStatusResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: AttendanceStatusData?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: AttendanceStatusData? = nil
    ) {
        self.success = success
        self.message = message
        self.code = code
        self.data = data
    }

    enum CodingKeys: String, CodingKey {
        case success
        case message
        case code
        case data
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = container.decodeLossyBool(forKey: .success)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        code = container.decodeLossyInt(forKey: .code)
        data = try container.decodeIfPresent(AttendanceStatusData.self, forKey: .data)
    }

    public var isBusinessSuccess: Bool {
        if success == false {
            return false
        }
        if let code = code, !(200...299).contains(code) {
            return false
        }
        return true
    }

    public var resolvedMessage: String? {
        let trimmed = message?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed?.isEmpty == false) ? trimmed : nil
    }
}

public struct AttendanceStatusData: Codable, Equatable {
    public let attendanceId: Int?
    public let compId: Int?
    public let empCode: String?
    public let attendanceType: String?
    public let unitCode: String?
    public let attendanceDate: String?
    public let checkInTime: String?
    public let checkInLatitude: Double?
    public let checkInLongitude: Double?
    public let checkInDistance: Double?
    public let checkInLocation: String?
    public let checkOutTime: String?
    public let checkOutLatitude: Double?
    public let checkOutLongitude: Double?
    public let checkOutDistance: Double?
    public let checkOutLocation: String?
    public let totalWorkingMinutes: Int?
    public let attendanceStatus: String?
    public let remarks: String?
    public let punchStatus: String?
    public let canPunchIn: Bool?
    public let canPunchOut: Bool?

    public init(
        attendanceId: Int? = nil,
        compId: Int? = nil,
        empCode: String? = nil,
        attendanceType: String? = nil,
        unitCode: String? = nil,
        attendanceDate: String? = nil,
        checkInTime: String? = nil,
        checkInLatitude: Double? = nil,
        checkInLongitude: Double? = nil,
        checkInDistance: Double? = nil,
        checkInLocation: String? = nil,
        checkOutTime: String? = nil,
        checkOutLatitude: Double? = nil,
        checkOutLongitude: Double? = nil,
        checkOutDistance: Double? = nil,
        checkOutLocation: String? = nil,
        totalWorkingMinutes: Int? = nil,
        attendanceStatus: String? = nil,
        remarks: String? = nil,
        punchStatus: String? = nil,
        canPunchIn: Bool? = nil,
        canPunchOut: Bool? = nil
    ) {
        self.attendanceId = attendanceId
        self.compId = compId
        self.empCode = empCode
        self.attendanceType = attendanceType
        self.unitCode = unitCode
        self.attendanceDate = attendanceDate
        self.checkInTime = checkInTime
        self.checkInLatitude = checkInLatitude
        self.checkInLongitude = checkInLongitude
        self.checkInDistance = checkInDistance
        self.checkInLocation = checkInLocation
        self.checkOutTime = checkOutTime
        self.checkOutLatitude = checkOutLatitude
        self.checkOutLongitude = checkOutLongitude
        self.checkOutDistance = checkOutDistance
        self.checkOutLocation = checkOutLocation
        self.totalWorkingMinutes = totalWorkingMinutes
        self.attendanceStatus = attendanceStatus
        self.remarks = remarks
        self.punchStatus = punchStatus
        self.canPunchIn = canPunchIn
        self.canPunchOut = canPunchOut
    }

    enum CodingKeys: String, CodingKey {
        case attendanceId
        case compId
        case empCode
        case attendanceType
        case unitCode
        case attendanceDate
        case checkInTime
        case checkInLatitude
        case checkInLongitude
        case checkInDistance
        case checkInLocation
        case checkOutTime
        case checkOutLatitude
        case checkOutLongitude
        case checkOutDistance
        case checkOutLocation
        case totalWorkingMinutes
        case attendanceStatus
        case remarks
        case punchStatus
        case canPunchIn
        case canPunchOut
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        attendanceId = container.decodeLossyInt(forKey: .attendanceId)
        compId = container.decodeLossyInt(forKey: .compId)
        empCode = container.decodeLossyString(forKey: .empCode)
        attendanceType = try container.decodeIfPresent(String.self, forKey: .attendanceType)
        unitCode = container.decodeLossyString(forKey: .unitCode)
        attendanceDate = try container.decodeIfPresent(String.self, forKey: .attendanceDate)
        checkInTime = try container.decodeIfPresent(String.self, forKey: .checkInTime)
        checkInLatitude = container.decodeLossyDouble(forKey: .checkInLatitude)
        checkInLongitude = container.decodeLossyDouble(forKey: .checkInLongitude)
        checkInDistance = container.decodeLossyDouble(forKey: .checkInDistance)
        checkInLocation = try container.decodeIfPresent(String.self, forKey: .checkInLocation)
        checkOutTime = try container.decodeIfPresent(String.self, forKey: .checkOutTime)
        checkOutLatitude = container.decodeLossyDouble(forKey: .checkOutLatitude)
        checkOutLongitude = container.decodeLossyDouble(forKey: .checkOutLongitude)
        checkOutDistance = container.decodeLossyDouble(forKey: .checkOutDistance)
        checkOutLocation = try container.decodeIfPresent(String.self, forKey: .checkOutLocation)
        totalWorkingMinutes = container.decodeLossyInt(forKey: .totalWorkingMinutes)
        attendanceStatus = try container.decodeIfPresent(String.self, forKey: .attendanceStatus)
        remarks = try container.decodeIfPresent(String.self, forKey: .remarks)
        punchStatus = try container.decodeIfPresent(String.self, forKey: .punchStatus)
        canPunchIn = container.decodeLossyBool(forKey: .canPunchIn)
        canPunchOut = container.decodeLossyBool(forKey: .canPunchOut)
    }
}

// MARK: - Get Attendance History Response

public struct AttendanceHistoryResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: [AttendanceHistoryRecord]?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: [AttendanceHistoryRecord]? = nil
    ) {
        self.success = success
        self.message = message
        self.code = code
        self.data = data
    }

    enum CodingKeys: String, CodingKey {
        case success
        case message
        case code
        case data
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = container.decodeLossyBool(forKey: .success)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        code = container.decodeLossyInt(forKey: .code)
        data = try container.decodeIfPresent([AttendanceHistoryRecord].self, forKey: .data)
    }

    public var isBusinessSuccess: Bool {
        if success == false {
            return false
        }
        if let code = code, !(200...299).contains(code) {
            return false
        }
        return true
    }

    public var resolvedMessage: String? {
        let trimmed = message?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed?.isEmpty == false) ? trimmed : nil
    }
}

public struct AttendanceHistoryRecord: Codable, Equatable {
    public let attendanceId: Int?
    public let compId: Int?
    public let empCode: String?
    public let unitCode: String?
    public let attendanceDate: String?
    public let checkInTime: String?
    public let checkInLatitude: Double?
    public let checkInLongitude: Double?
    public let checkInDistance: Double?
    public let checkInLocation: String?
    public let checkOutTime: String?
    public let checkOutLatitude: Double?
    public let checkOutLongitude: Double?
    public let checkOutDistance: Double?
    public let checkOutLocation: String?
    public let totalWorkingMinutes: Int?
    public let attendanceStatus: String?
    public let remarks: String?
    public let attendanceType: String?

    public init(
        attendanceId: Int? = nil,
        compId: Int? = nil,
        empCode: String? = nil,
        unitCode: String? = nil,
        attendanceDate: String? = nil,
        checkInTime: String? = nil,
        checkInLatitude: Double? = nil,
        checkInLongitude: Double? = nil,
        checkInDistance: Double? = nil,
        checkInLocation: String? = nil,
        checkOutTime: String? = nil,
        checkOutLatitude: Double? = nil,
        checkOutLongitude: Double? = nil,
        checkOutDistance: Double? = nil,
        checkOutLocation: String? = nil,
        totalWorkingMinutes: Int? = nil,
        attendanceStatus: String? = nil,
        remarks: String? = nil,
        attendanceType: String? = nil
    ) {
        self.attendanceId = attendanceId
        self.compId = compId
        self.empCode = empCode
        self.unitCode = unitCode
        self.attendanceDate = attendanceDate
        self.checkInTime = checkInTime
        self.checkInLatitude = checkInLatitude
        self.checkInLongitude = checkInLongitude
        self.checkInDistance = checkInDistance
        self.checkInLocation = checkInLocation
        self.checkOutTime = checkOutTime
        self.checkOutLatitude = checkOutLatitude
        self.checkOutLongitude = checkOutLongitude
        self.checkOutDistance = checkOutDistance
        self.checkOutLocation = checkOutLocation
        self.totalWorkingMinutes = totalWorkingMinutes
        self.attendanceStatus = attendanceStatus
        self.remarks = remarks
        self.attendanceType = attendanceType
    }

    enum CodingKeys: String, CodingKey {
        case attendanceId
        case compId
        case empCode
        case unitCode
        case attendanceDate
        case checkInTime
        case checkInLatitude
        case checkInLongitude
        case checkInDistance
        case checkInLocation
        case checkOutTime
        case checkOutLatitude
        case checkOutLongitude
        case checkOutDistance
        case checkOutLocation
        case totalWorkingMinutes
        case attendanceStatus
        case remarks
        case attendanceType
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        attendanceId = container.decodeLossyInt(forKey: .attendanceId)
        compId = container.decodeLossyInt(forKey: .compId)
        empCode = container.decodeLossyString(forKey: .empCode)
        unitCode = container.decodeLossyString(forKey: .unitCode)
        attendanceDate = try container.decodeIfPresent(String.self, forKey: .attendanceDate)
        checkInTime = try container.decodeIfPresent(String.self, forKey: .checkInTime)
        checkInLatitude = container.decodeLossyDouble(forKey: .checkInLatitude)
        checkInLongitude = container.decodeLossyDouble(forKey: .checkInLongitude)
        checkInDistance = container.decodeLossyDouble(forKey: .checkInDistance)
        checkInLocation = try container.decodeIfPresent(String.self, forKey: .checkInLocation)
        checkOutTime = try container.decodeIfPresent(String.self, forKey: .checkOutTime)
        checkOutLatitude = container.decodeLossyDouble(forKey: .checkOutLatitude)
        checkOutLongitude = container.decodeLossyDouble(forKey: .checkOutLongitude)
        checkOutDistance = container.decodeLossyDouble(forKey: .checkOutDistance)
        checkOutLocation = try container.decodeIfPresent(String.self, forKey: .checkOutLocation)
        totalWorkingMinutes = container.decodeLossyInt(forKey: .totalWorkingMinutes)
        attendanceStatus = try container.decodeIfPresent(String.self, forKey: .attendanceStatus)
        remarks = try container.decodeIfPresent(String.self, forKey: .remarks)
        attendanceType = try container.decodeIfPresent(String.self, forKey: .attendanceType)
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
