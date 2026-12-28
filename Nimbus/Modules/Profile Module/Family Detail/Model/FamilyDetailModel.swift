//
//  FamilyDetailModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import Foundation

// MARK: - Employee Family API Response

public struct EmployeeFamilyResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: [EmployeeFamilyData]?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: [EmployeeFamilyData]? = nil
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

// MARK: - Employee Family Data (Used Parameters Only)

public struct EmployeeFamilyData: Codable, Equatable {
    public let nomineeName: String?
    public let dob: String?
    public let address: String?
    public let relationTo: String?
    public let residingWith: String?
    public let isDependent: String?
    public let pfNominee: String?

    public init(
        nomineeName: String? = nil,
        dob: String? = nil,
        address: String? = nil,
        relationTo: String? = nil,
        residingWith: String? = nil,
        isDependent: String? = nil,
        pfNominee: String? = nil
    ) {
        self.nomineeName = nomineeName
        self.dob = dob
        self.address = address
        self.relationTo = relationTo
        self.residingWith = residingWith
        self.isDependent = isDependent
        self.pfNominee = pfNominee
    }

    enum CodingKeys: String, CodingKey {
        case nomineeName
        case dob
        case address
        case relationTo
        case residingWith
        case isDependent
        case pfNominee
    }
}

// MARK: - UI Display Model

public struct FamilyDetailDisplayModel: Equatable {
    public let nomineeName: String
    public let dob: String
    public let address: String
    public let relationTo: String
    public let pfNominee: String
    public let isDependent: String
    public let residingWith: String

    public init(
        nomineeName: String,
        dob: String,
        address: String,
        relationTo: String,
        pfNominee: String,
        isDependent: String,
        residingWith: String
    ) {
        self.nomineeName = nomineeName
        self.dob = dob
        self.address = address
        self.relationTo = relationTo
        self.pfNominee = pfNominee
        self.isDependent = isDependent
        self.residingWith = residingWith
    }
}
