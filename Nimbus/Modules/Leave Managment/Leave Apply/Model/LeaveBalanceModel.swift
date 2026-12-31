//
//  LeaveBalanceModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import Foundation

// MARK: - Employee Leave Balance API Response

public struct EmployeeLeaveResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: EmployeeLeaveData?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: EmployeeLeaveData? = nil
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
        data = try container.decodeIfPresent(EmployeeLeaveData.self, forKey: .data)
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

// MARK: - Employee Leave Balance Data

public struct EmployeeLeaveData: Codable, Equatable {
    public let id: Int?
    public let el: Double?
    public let cl: Double?
    public let pl: Double?
    public let compOff: Double?
    public let rh: Double?
    public let al: Double?
    public let ml: Double?
    public let mcl: Double?
    public let weekDaysPattern: String?
    public let appImg: String?
    public let approverName: String?
    public let approverContact: String?
    public let approverEmail: String?

    public init(
        id: Int? = nil,
        el: Double? = nil,
        cl: Double? = nil,
        pl: Double? = nil,
        compOff: Double? = nil,
        rh: Double? = nil,
        al: Double? = nil,
        ml: Double? = nil,
        mcl: Double? = nil,
        weekDaysPattern: String? = nil,
        appImg: String? = nil,
        approverName: String? = nil,
        approverContact: String? = nil,
        approverEmail: String? = nil
    ) {
        self.id = id
        self.el = el
        self.cl = cl
        self.pl = pl
        self.compOff = compOff
        self.rh = rh
        self.al = al
        self.ml = ml
        self.mcl = mcl
        self.weekDaysPattern = weekDaysPattern
        self.appImg = appImg
        self.approverName = approverName
        self.approverContact = approverContact
        self.approverEmail = approverEmail
    }

    enum CodingKeys: String, CodingKey {
        case id
        case el
        case cl
        case pl
        case compOff
        case rh
        case al
        case ml
        case mcl
        case weekDaysPattern
        case appImg
        case approverName
        case approverContact
        case approverEmail
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossyInt(forKey: .id)
        el = container.decodeLossyDouble(forKey: .el)
        cl = container.decodeLossyDouble(forKey: .cl)
        pl = container.decodeLossyDouble(forKey: .pl)
        compOff = container.decodeLossyDouble(forKey: .compOff)
        rh = container.decodeLossyDouble(forKey: .rh)
        al = container.decodeLossyDouble(forKey: .al)
        ml = container.decodeLossyDouble(forKey: .ml)
        mcl = container.decodeLossyDouble(forKey: .mcl)
        weekDaysPattern = container.decodeLossyString(forKey: .weekDaysPattern)
        appImg = container.decodeLossyString(forKey: .appImg)
        approverName = container.decodeLossyString(forKey: .approverName)
        approverContact = container.decodeLossyString(forKey: .approverContact)
        approverEmail = container.decodeLossyString(forKey: .approverEmail)
    }
}

// MARK: - Lossy Decoding Helpers

private extension KeyedDecodingContainer {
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
