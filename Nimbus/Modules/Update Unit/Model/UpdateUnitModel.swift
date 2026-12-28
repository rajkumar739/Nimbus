//
//  UpdateUnitModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

// MARK: - Unit List Response

public struct UnitListResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: [UnitDetails]?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: [UnitDetails]? = nil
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

// MARK: - Unit Details

public struct UnitDetails: Codable, Equatable {
    public let unitCode: String?
    public let unitName: String?
    public let latitude: Double?
    public let longitude: Double?

    public init(
        unitCode: String? = nil,
        unitName: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil
    ) {
        self.unitCode = unitCode
        self.unitName = unitName
        self.latitude = latitude
        self.longitude = longitude
    }

    enum CodingKeys: String, CodingKey {
        case unitCode
        case unitName
        case latitude
        case longitude
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        unitCode = container.decodeLossyString(forKey: .unitCode)
        unitName = try container.decodeIfPresent(String.self, forKey: .unitName)
        latitude = container.decodeLossyDouble(forKey: .latitude)
        longitude = container.decodeLossyDouble(forKey: .longitude)
    }

    public var trimmedUnitCode: String {
        return unitCode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    public var trimmedUnitName: String {
        let raw = unitName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let collapsed = raw
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return collapsed.isEmpty ? "N/A" : collapsed
    }

    /// True only when both latitude and longitude are present (non-null).
    public var hasLocationCoordinates: Bool {
        return latitude != nil && longitude != nil
    }

    public var locationUpdatedStatusText: String {
        return hasLocationCoordinates
            ? AppConstants.Strings.unitLocationUpdatedYes
            : AppConstants.Strings.unitLocationUpdatedNo
    }

    public var formattedCoordinates: String? {
        guard let latitude = latitude, let longitude = longitude else {
            return nil
        }
        return "\(latitude), \(longitude)"
    }
}

// MARK: - Update Unit Location Request & Response

public struct UpdateUnitLocationRequest: Codable, Equatable {
    public let unitCode: String
    public let latitude: Double
    public let longitude: Double
    public let location: String

    public init(
        unitCode: String,
        latitude: Double,
        longitude: Double,
        location: String
    ) {
        self.unitCode = unitCode
        self.latitude = latitude
        self.longitude = longitude
        self.location = location
    }
}

public struct UpdateUnitLocationResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let responseCode: String?
    public let responseMessage: String?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        responseCode: String? = nil,
        responseMessage: String? = nil
    ) {
        self.success = success
        self.message = message
        self.code = code
        self.responseCode = responseCode
        self.responseMessage = responseMessage
    }

    enum CodingKeys: String, CodingKey {
        case success
        case message
        case code
        case responseCode
        case responseMessage
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = container.decodeLossyBool(forKey: .success)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        code = container.decodeLossyInt(forKey: .code)
        responseCode = container.decodeLossyString(forKey: .responseCode)
        responseMessage = try container.decodeIfPresent(String.self, forKey: .responseMessage)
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
        let candidates = [message, responseMessage]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}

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

    func decodeLossyDouble(forKey key: Key) -> Double? {
        if let doubleValue = try? decodeIfPresent(Double.self, forKey: key) {
            return doubleValue
        }
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return Double(intValue)
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            let trimmed = stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, trimmed.lowercased() != "null" {
                return Double(trimmed)
            }
        }
        return nil
    }
}
