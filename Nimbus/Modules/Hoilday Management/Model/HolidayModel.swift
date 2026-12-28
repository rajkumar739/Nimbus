//
//  HolidayModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 15/12/26.
//

import Foundation

// MARK: - Holiday States API Response

public struct HolidayStatesResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: [HolidayState]?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: [HolidayState]? = nil
    ) {
        self.success = success
        self.message = message
        self.code = code
        self.data = data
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

// MARK: - Holiday State

public struct HolidayState: Codable, Equatable {
    public let stateCode: Int?
    public let stateName: String?

    public init(stateCode: Int? = nil, stateName: String? = nil) {
        self.stateCode = stateCode
        self.stateName = stateName
    }

    enum CodingKeys: String, CodingKey {
        case stateCode
        case stateName
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        stateCode = container.decodeLossyInt(forKey: .stateCode)
        stateName = try container.decodeIfPresent(String.self, forKey: .stateName)
    }

    public var displayName: String {
        let raw = stateName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}

// MARK: - Holiday Calendar API Response

public struct HolidayCalendarResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: [HolidayCalendarRecord]?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: [HolidayCalendarRecord]? = nil
    ) {
        self.success = success
        self.message = message
        self.code = code
        self.data = data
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

// MARK: - Holiday Calendar Record

public struct HolidayCalendarRecord: Codable, Equatable {
    public let id: Int?
    public let holidayName: String?
    public let holidayDate: String?
    public let remark: String?
    public let dayName: String?
    public let monthYear: String?
    public let isWeekend: Bool?
    public let stateName: String?

    public init(
        id: Int? = nil,
        holidayName: String? = nil,
        holidayDate: String? = nil,
        remark: String? = nil,
        dayName: String? = nil,
        monthYear: String? = nil,
        isWeekend: Bool? = nil,
        stateName: String? = nil
    ) {
        self.id = id
        self.holidayName = holidayName
        self.holidayDate = holidayDate
        self.remark = remark
        self.dayName = dayName
        self.monthYear = monthYear
        self.isWeekend = isWeekend
        self.stateName = stateName
    }

    enum CodingKeys: String, CodingKey {
        case id
        case holidayName
        case holidayDate
        case remark
        case dayName
        case monthYear
        case isWeekend
        case stateName
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossyInt(forKey: .id)
        holidayName = try container.decodeIfPresent(String.self, forKey: .holidayName)
        holidayDate = try container.decodeIfPresent(String.self, forKey: .holidayDate)
        remark = try container.decodeIfPresent(String.self, forKey: .remark)
        dayName = try container.decodeIfPresent(String.self, forKey: .dayName)
        monthYear = try container.decodeIfPresent(String.self, forKey: .monthYear)
        isWeekend = try container.decodeIfPresent(Bool.self, forKey: .isWeekend)
        stateName = try container.decodeIfPresent(String.self, forKey: .stateName)
    }
}

// MARK: - Holiday Calendar UI Models

public struct HolidayCalendarItem: Equatable {
    public let id: Int?
    public let name: String
    public let dateText: String
    public let monthYear: String
    public let remark: String?
    public let isWeekend: Bool
    public let state: String?

    public init(
        id: Int? = nil,
        name: String,
        dateText: String,
        monthYear: String,
        remark: String? = nil,
        isWeekend: Bool = false,
        state: String?
    ) {
        self.id = id
        self.name = name
        self.dateText = dateText
        self.monthYear = monthYear
        self.remark = remark
        self.isWeekend = isWeekend
        self.state = state
    }

    public var isStateHoliday: Bool {
        return state != nil
    }
}

public struct HolidayCalendarSection: Equatable {
    public let monthYear: String
    public let items: [HolidayCalendarItem]

    public init(monthYear: String, items: [HolidayCalendarItem]) {
        self.monthYear = monthYear
        self.items = items
    }
}

private extension KeyedDecodingContainer {
    func decodeLossyInt(forKey key: Key) -> Int? {
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return intValue
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            let trimmed = stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            return Int(trimmed)
        }
        return nil
    }
}
