//
//  PhysicalDetailModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Employee Physical Details API Response

public struct EmployeePhysicalDetailsResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: EmployeePhysicalDetailsData?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: EmployeePhysicalDetailsData? = nil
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

// MARK: - Employee Physical Details Data (Used Parameters Only)

public struct EmployeePhysicalDetailsData: Codable, Equatable {
    public let height: String?
    public let weight: String?
    public let bloodGroup: String?
    public let medicalHistory: String?

    public init(
        height: String? = nil,
        weight: String? = nil,
        bloodGroup: String? = nil,
        medicalHistory: String? = nil
    ) {
        self.height = height
        self.weight = weight
        self.bloodGroup = bloodGroup
        self.medicalHistory = medicalHistory
    }

    enum CodingKeys: String, CodingKey {
        case height
        case weight
        case bloodGroup = "bloodgroup"
        case medicalHistory
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        height = container.decodeLossyString(forKey: .height)
        weight = container.decodeLossyString(forKey: .weight)
        bloodGroup = try container.decodeIfPresent(String.self, forKey: .bloodGroup)
        medicalHistory = try container.decodeIfPresent(String.self, forKey: .medicalHistory)
    }
}

// MARK: - UI Display Model

public struct PhysicalDetailDisplayModel: Equatable {
    public let height: String
    public let weight: String
    public let bloodGroup: String
    public let medicalHistory: String

    public init(
        height: String,
        weight: String,
        bloodGroup: String,
        medicalHistory: String
    ) {
        self.height = height
        self.weight = weight
        self.bloodGroup = bloodGroup
        self.medicalHistory = medicalHistory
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
        if let doubleValue = try? decodeIfPresent(Double.self, forKey: key) {
            return String(doubleValue)
        }
        return nil
    }
}
