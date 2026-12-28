//
//  CommunicationDetailModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Employee Communication API Response

public struct EmployeeCommunicationResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: EmployeeCommunicationData?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: EmployeeCommunicationData? = nil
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

// MARK: - Employee Communication Data (Used Parameters Only)

public struct EmployeeCommunicationData: Codable, Equatable {
    // Present Address
    public let doorNo1: String?
    public let streetName1: String?
    public let pin1: String?
    public let state1: String?
    public let district1: String?
    public let tehsil1: String?
    public let areaName1: String?

    // Permanent Address
    public let village: String?
    public let po: String?
    public let pin: String?
    public let state: String?
    public let dist: String?
    public let tehsil: String?
    public let ps: String?
    public let nrs: String?

    public init(
        doorNo1: String? = nil,
        streetName1: String? = nil,
        pin1: String? = nil,
        state1: String? = nil,
        district1: String? = nil,
        tehsil1: String? = nil,
        areaName1: String? = nil,
        village: String? = nil,
        po: String? = nil,
        pin: String? = nil,
        state: String? = nil,
        dist: String? = nil,
        tehsil: String? = nil,
        ps: String? = nil,
        nrs: String? = nil
    ) {
        self.doorNo1 = doorNo1
        self.streetName1 = streetName1
        self.pin1 = pin1
        self.state1 = state1
        self.district1 = district1
        self.tehsil1 = tehsil1
        self.areaName1 = areaName1
        self.village = village
        self.po = po
        self.pin = pin
        self.state = state
        self.dist = dist
        self.tehsil = tehsil
        self.ps = ps
        self.nrs = nrs
    }

    enum CodingKeys: String, CodingKey {
        case doorNo1
        case streetName1
        case pin1
        case state1
        case district1
        case tehsil1
        case areaName1
        case village
        case po
        case pin
        case state
        case dist
        case tehsil
        case ps
        case nrs
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        doorNo1 = try container.decodeIfPresent(String.self, forKey: .doorNo1)
        streetName1 = try container.decodeIfPresent(String.self, forKey: .streetName1)
        pin1 = container.decodeLossyString(forKey: .pin1)
        state1 = try container.decodeIfPresent(String.self, forKey: .state1)
        district1 = try container.decodeIfPresent(String.self, forKey: .district1)
        tehsil1 = try container.decodeIfPresent(String.self, forKey: .tehsil1)
        areaName1 = try container.decodeIfPresent(String.self, forKey: .areaName1)
        village = try container.decodeIfPresent(String.self, forKey: .village)
        po = try container.decodeIfPresent(String.self, forKey: .po)
        pin = container.decodeLossyString(forKey: .pin)
        state = try container.decodeIfPresent(String.self, forKey: .state)
        dist = try container.decodeIfPresent(String.self, forKey: .dist)
        tehsil = try container.decodeIfPresent(String.self, forKey: .tehsil)
        ps = try container.decodeIfPresent(String.self, forKey: .ps)
        nrs = try container.decodeIfPresent(String.self, forKey: .nrs)
    }
}

// MARK: - UI Display Model

public struct CommunicationDetailDisplayModel: Equatable {
    // Present Address
    public let presentVillage: String
    public let presentStreet: String
    public let presentPoliceStation: String
    public let presentTehsil: String
    public let presentDistrict: String
    public let presentState: String
    public let presentPinCode: String
    public let presentNRS: String
    public let presentTQ: String

    // Permanent Address
    public let permanentVillage: String
    public let permanentStreet: String
    public let permanentPoliceStation: String
    public let permanentTehsil: String
    public let permanentDistrict: String
    public let permanentState: String
    public let permanentPinCode: String
    public let permanentNRS: String
    public let permanentTQ: String

    public init(
        presentVillage: String,
        presentStreet: String,
        presentPoliceStation: String,
        presentTehsil: String,
        presentDistrict: String,
        presentState: String,
        presentPinCode: String,
        presentNRS: String,
        presentTQ: String,
        permanentVillage: String,
        permanentStreet: String,
        permanentPoliceStation: String,
        permanentTehsil: String,
        permanentDistrict: String,
        permanentState: String,
        permanentPinCode: String,
        permanentNRS: String,
        permanentTQ: String
    ) {
        self.presentVillage = presentVillage
        self.presentStreet = presentStreet
        self.presentPoliceStation = presentPoliceStation
        self.presentTehsil = presentTehsil
        self.presentDistrict = presentDistrict
        self.presentState = presentState
        self.presentPinCode = presentPinCode
        self.presentNRS = presentNRS
        self.presentTQ = presentTQ
        self.permanentVillage = permanentVillage
        self.permanentStreet = permanentStreet
        self.permanentPoliceStation = permanentPoliceStation
        self.permanentTehsil = permanentTehsil
        self.permanentDistrict = permanentDistrict
        self.permanentState = permanentState
        self.permanentPinCode = permanentPinCode
        self.permanentNRS = permanentNRS
        self.permanentTQ = permanentTQ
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
