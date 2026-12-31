//
//  LeaveApplyModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation
import UIKit

// MARK: - Employee Calendar Day Type & UI Model

public enum EmployeeCalendarDayType: Equatable {
    case workingDay
    case weekOff
    case holiday
    case restrictedHoliday

    public init(
        dayType: String?,
        isWeekOff: Bool?,
        isHoliday: Bool?,
        isRestrictedHoliday: Bool?
    ) {
        if isHoliday == true {
            self = .holiday
            return
        }
        if isRestrictedHoliday == true {
            self = .restrictedHoliday
            return
        }
        if isWeekOff == true {
            self = .weekOff
            return
        }

        let normalized = (dayType ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")

        switch normalized {
        case "holiday", "hoilday", "h":
            self = .holiday
        case "restrictedholiday", "rh":
            self = .restrictedHoliday
        case "weekoff", "weeklyoff", "wo", "weekend":
            self = .weekOff
        default:
            self = .workingDay
        }
    }

    public var badgeCode: String? {
        switch self {
        case .workingDay:
            return nil
        case .weekOff:
            return "WO"
        case .holiday:
            return "H"
        case .restrictedHoliday:
            return "RH"
        }
    }

    public var displayTitle: String {
        switch self {
        case .workingDay:
            return "Working Day"
        case .weekOff:
            return "Week Off"
        case .holiday:
            return "Holiday"
        case .restrictedHoliday:
            return "Restricted Holiday"
        }
    }

    public var textColor: UIColor {
        switch self {
        case .workingDay:
            return AppColors.textPrimary
        case .weekOff:
            if #available(iOS 13.0, *) {
                return UIColor { traitCollection in
                    traitCollection.userInterfaceStyle == .dark
                        ? UIColor(hex: "#CBD5E1")
                        : UIColor(hex: "#475569")
                }
            }
            return UIColor(hex: "#475569")
        case .holiday:
            return AppColors.tealAccent
        case .restrictedHoliday:
            return AppColors.amberText
        }
    }

    public var fillColor: UIColor {
        switch self {
        case .workingDay:
            return .clear
        case .weekOff:
            if #available(iOS 13.0, *) {
                return UIColor { traitCollection in
                    traitCollection.userInterfaceStyle == .dark
                        ? UIColor(hex: "#334155")
                        : UIColor(hex: "#E2E8F0")
                }
            }
            return UIColor(hex: "#E2E8F0")
        case .holiday:
            return AppColors.tealTint
        case .restrictedHoliday:
            return AppColors.amberBackground
        }
    }

    public var badgeColor: UIColor {
        switch self {
        case .workingDay:
            return .clear
        case .weekOff:
            return AppColors.textSecondary
        case .holiday:
            return AppColors.tealAccent
        case .restrictedHoliday:
            return AppColors.amberText
        }
    }
}

public struct EmployeeCalendarDayInfo: Equatable {
    public let dayKey: String
    public let date: Date
    public let dayType: EmployeeCalendarDayType
    public let dayTypeText: String
    public let eventTitle: String?

    public init(
        dayKey: String,
        date: Date,
        dayType: EmployeeCalendarDayType,
        dayTypeText: String,
        eventTitle: String? = nil
    ) {
        self.dayKey = dayKey
        self.date = date
        self.dayType = dayType
        self.dayTypeText = dayTypeText
        self.eventTitle = eventTitle
    }
}

public struct LeaveDateRangeSummary: Equatable {
    public let totalCalendarDays: Int
    public let leaveDays: Int
    public let weekOffDays: Int
    public let holidayDays: Int
    public let restrictedHolidayDays: Int

    public static let empty = LeaveDateRangeSummary(
        totalCalendarDays: 0,
        leaveDays: 0,
        weekOffDays: 0,
        holidayDays: 0,
        restrictedHolidayDays: 0
    )

    public init(
        totalCalendarDays: Int,
        leaveDays: Int,
        weekOffDays: Int,
        holidayDays: Int,
        restrictedHolidayDays: Int
    ) {
        self.totalCalendarDays = totalCalendarDays
        self.leaveDays = leaveDays
        self.weekOffDays = weekOffDays
        self.holidayDays = holidayDays
        self.restrictedHolidayDays = restrictedHolidayDays
    }
}

// MARK: - Employee Calendar API Response

public struct EmployeeCalendarResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: [EmployeeCalendarDayRecord]?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: [EmployeeCalendarDayRecord]? = nil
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
        data = try container.decodeIfPresent([EmployeeCalendarDayRecord].self, forKey: .data)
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

public struct EmployeeCalendarDayRecord: Codable, Equatable {
    public let calendarDate: String?
    public let dayNumber: Int?
    public let dayName: String?
    public let monthYear: String?
    public let weekNo: Int?
    public let isWeekOff: Bool?
    public let weekOffName: String?
    public let weekPattern: String?
    public let isHoliday: Bool?
    public let holidayName: String?
    public let holidayRemark: String?
    public let isRestrictedHoliday: Bool?
    public let restrictedHolidayName: String?
    public let dayType: String?
    public let calendarTitle: String?

    public init(
        calendarDate: String? = nil,
        dayNumber: Int? = nil,
        dayName: String? = nil,
        monthYear: String? = nil,
        weekNo: Int? = nil,
        isWeekOff: Bool? = nil,
        weekOffName: String? = nil,
        weekPattern: String? = nil,
        isHoliday: Bool? = nil,
        holidayName: String? = nil,
        holidayRemark: String? = nil,
        isRestrictedHoliday: Bool? = nil,
        restrictedHolidayName: String? = nil,
        dayType: String? = nil,
        calendarTitle: String? = nil
    ) {
        self.calendarDate = calendarDate
        self.dayNumber = dayNumber
        self.dayName = dayName
        self.monthYear = monthYear
        self.weekNo = weekNo
        self.isWeekOff = isWeekOff
        self.weekOffName = weekOffName
        self.weekPattern = weekPattern
        self.isHoliday = isHoliday
        self.holidayName = holidayName
        self.holidayRemark = holidayRemark
        self.isRestrictedHoliday = isRestrictedHoliday
        self.restrictedHolidayName = restrictedHolidayName
        self.dayType = dayType
        self.calendarTitle = calendarTitle
    }

    enum CodingKeys: String, CodingKey {
        case calendarDate
        case dayNumber
        case dayName
        case monthYear
        case weekNo
        case isWeekOff
        case weekOffName
        case weekPattern
        case isHoliday
        case holidayName
        case holidayRemark
        case isRestrictedHoliday
        case restrictedHolidayName
        case dayType
        case calendarTitle
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        calendarDate = try container.decodeIfPresent(String.self, forKey: .calendarDate)
        dayNumber = container.decodeLossyInt(forKey: .dayNumber)
        dayName = try container.decodeIfPresent(String.self, forKey: .dayName)
        monthYear = try container.decodeIfPresent(String.self, forKey: .monthYear)
        weekNo = container.decodeLossyInt(forKey: .weekNo)
        isWeekOff = container.decodeLossyBool(forKey: .isWeekOff)
        weekOffName = try container.decodeIfPresent(String.self, forKey: .weekOffName)
        weekPattern = try container.decodeIfPresent(String.self, forKey: .weekPattern)
        isHoliday = container.decodeLossyBool(forKey: .isHoliday)
        holidayName = try container.decodeIfPresent(String.self, forKey: .holidayName)
        holidayRemark = try container.decodeIfPresent(String.self, forKey: .holidayRemark)
        isRestrictedHoliday = container.decodeLossyBool(forKey: .isRestrictedHoliday)
        restrictedHolidayName = try container.decodeIfPresent(String.self, forKey: .restrictedHolidayName)
        dayType = try container.decodeIfPresent(String.self, forKey: .dayType)
        calendarTitle = try container.decodeIfPresent(String.self, forKey: .calendarTitle)
    }
}

// MARK: - Apply Leave Request

public struct ApplyLeaveRequest: Equatable {
    public let leaveType: String
    public let startDate: String
    public let endDate: String
    public let totalLeave: String
    public let reason: String
    public let remark: String
    public let file: MultipartFormFile?

    public init(
        leaveType: String,
        startDate: String,
        endDate: String,
        totalLeave: String,
        reason: String,
        remark: String = "",
        file: MultipartFormFile? = nil
    ) {
        self.leaveType = leaveType
        self.startDate = startDate
        self.endDate = endDate
        self.totalLeave = totalLeave
        self.reason = reason
        self.remark = remark
        self.file = file
    }

    /// Encodes the leave request fields and optional file attachment into `multipart/form-data`.
    public func makeMultipartFormData(boundary: String = "Boundary-\(UUID().uuidString)") -> MultipartFormData {
        var formData = MultipartFormData(boundary: boundary)
        formData.appendTextField(name: "LeaveType", value: leaveType)
        formData.appendTextField(name: "StartDate", value: startDate)
        formData.appendTextField(name: "EndDate", value: endDate)
        formData.appendTextField(name: "TotalLeave", value: totalLeave)
        formData.appendTextField(name: "Reason", value: reason)
        formData.appendTextField(name: "Remark", value: remark)
        if let file = file {
            formData.appendFileField(
                name: "File",
                fileName: file.fileName,
                mimeType: file.mimeType,
                data: file.data
            )
        }
        return formData
    }
}

// MARK: - Apply Leave Response

public struct ApplyLeaveResponse: Codable, Equatable {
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
