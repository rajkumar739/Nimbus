//
//  BirthdayModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

// MARK: - Employee Events API Response

public struct EmployeeEventsResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: [EmployeeEventRecord]?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: [EmployeeEventRecord]? = nil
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

// MARK: - Employee Event Record

public struct EmployeeEventRecord: Codable, Equatable {
    public let seq: String?
    public let type: String?
    public let date: String?
    public let eventDate: String?
    public let empCode: String?
    public let empname: String?
    public let designation: String?
    public let emailID: String?
    public let contact: String?
    public let image: String?
    public let dayName: String?
    public let monthYear: String?
    public let daysRemaining: Int?
    public let yearsCompleted: Int?

    public init(
        seq: String? = nil,
        type: String? = nil,
        date: String? = nil,
        eventDate: String? = nil,
        empCode: String? = nil,
        empname: String? = nil,
        designation: String? = nil,
        emailID: String? = nil,
        contact: String? = nil,
        image: String? = nil,
        dayName: String? = nil,
        monthYear: String? = nil,
        daysRemaining: Int? = nil,
        yearsCompleted: Int? = nil
    ) {
        self.seq = seq
        self.type = type
        self.date = date
        self.eventDate = eventDate
        self.empCode = empCode
        self.empname = empname
        self.designation = designation
        self.emailID = emailID
        self.contact = contact
        self.image = image
        self.dayName = dayName
        self.monthYear = monthYear
        self.daysRemaining = daysRemaining
        self.yearsCompleted = yearsCompleted
    }

    enum CodingKeys: String, CodingKey {
        case seq
        case type
        case date
        case eventDate
        case empCode
        case empname
        case designation
        case emailID
        case contact
        case image
        case dayName
        case monthYear
        case daysRemaining
        case yearsCompleted
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        seq = try container.decodeIfPresent(String.self, forKey: .seq)
        type = try container.decodeIfPresent(String.self, forKey: .type)
        date = try container.decodeIfPresent(String.self, forKey: .date)
        eventDate = try container.decodeIfPresent(String.self, forKey: .eventDate)
        empCode = container.decodeLossyString(forKey: .empCode)
        empname = try container.decodeIfPresent(String.self, forKey: .empname)
        designation = try container.decodeIfPresent(String.self, forKey: .designation)
        emailID = try container.decodeIfPresent(String.self, forKey: .emailID)
        contact = container.decodeLossyString(forKey: .contact)
        image = try container.decodeIfPresent(String.self, forKey: .image)
        dayName = try container.decodeIfPresent(String.self, forKey: .dayName)
        monthYear = try container.decodeIfPresent(String.self, forKey: .monthYear)
        daysRemaining = container.decodeLossyInt(forKey: .daysRemaining)
        yearsCompleted = container.decodeLossyInt(forKey: .yearsCompleted)
    }
}

// MARK: - UI Models

/// Semantic avatar background tones for birthday cards.
public enum BirthdayAvatarTone: CaseIterable {
    case teal
    case indigo
    case burntOrange
    case oceanBlue

    var backgroundColor: UIColor {
        switch self {
        case .teal:
            return AppColors.tealAccent
        case .indigo:
            return AppColors.royalBlue
        case .burntOrange:
            return UIColor(hex: "#C2410C")
        case .oceanBlue:
            return UIColor(hex: "#0369A1")
        }
    }
}

/// Represents a colleague's birthday entry.
public struct BirthdayPerson: Equatable {
    public let id: String
    public let empCode: String
    public let name: String
    public let initials: String
    public let designation: String
    public let subtitle: String
    public let dateText: String
    public let imageURL: String?
    public let isToday: Bool
    public let avatarTone: BirthdayAvatarTone
    public var hasSentWish: Bool
    public let contact: String?
    public let emailID: String?

    public init(
        id: String,
        empCode: String = "",
        name: String,
        initials: String,
        designation: String = "",
        subtitle: String = "",
        dateText: String,
        imageURL: String? = nil,
        isToday: Bool,
        avatarTone: BirthdayAvatarTone,
        hasSentWish: Bool = false,
        contact: String? = nil,
        emailID: String? = nil
    ) {
        self.id = id
        self.empCode = empCode
        self.name = name
        self.initials = initials
        self.designation = designation
        self.subtitle = subtitle
        self.dateText = dateText
        self.imageURL = imageURL
        self.isToday = isToday
        self.avatarTone = avatarTone
        self.hasSentWish = hasSentWish
        self.contact = contact
        self.emailID = emailID
    }
}

/// Represents a grouped section in the birthdays list (e.g. Today, Upcoming).
public struct BirthdaySection: Equatable {
    public let title: String
    public var items: [BirthdayPerson]

    public init(title: String, items: [BirthdayPerson]) {
        self.title = title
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
}
