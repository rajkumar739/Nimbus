//
//  CompanySelectionModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

// MARK: - Company Selection Request

public struct CompanyDatabaseRequest: Codable, Equatable {
    public let compID: Int
    public let empCode: String

    public init(compID: Int, empCode: String) {
        self.compID = compID
        self.empCode = empCode
    }
}

// MARK: - Company Selection Response

public struct CompanyDatabaseResponse: Codable, Equatable {
    public let code: Int?
    public let success: Bool?
    public let message: String?
    public let token: String?
    public let accessToken: String?
    public let refreshToken: String?
    public let expiresIn: Int?
    public let compID: Int?
    public let compName: String?
    public let empCode: String?
    public let userID: String?
    public let unitCode: Int?
    public let latitude: Double?
    public let longitude: Double?
    public let location: String?
    public let faceID: String?
    public let data: CompanyDatabaseData?

    public init(
        code: Int? = nil,
        success: Bool? = nil,
        message: String? = nil,
        token: String? = nil,
        accessToken: String? = nil,
        refreshToken: String? = nil,
        expiresIn: Int? = nil,
        compID: Int? = nil,
        compName: String? = nil,
        empCode: String? = nil,
        userID: String? = nil,
        unitCode: Int? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        location: String? = nil,
        faceID: String? = nil,
        data: CompanyDatabaseData? = nil
    ) {
        self.code = code
        self.success = success
        self.message = message
        self.token = token
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresIn = expiresIn
        self.compID = compID
        self.compName = compName
        self.empCode = empCode
        self.userID = userID
        self.unitCode = unitCode
        self.latitude = latitude
        self.longitude = longitude
        self.location = location
        self.faceID = faceID
        self.data = data
    }

    enum CodingKeys: String, CodingKey {
        case code, success, message, token, accessToken, refreshToken, expiresIn
        case compID, compName, empCode, userID, unitCode, latitude, longitude, location, faceID, data
    }

    private enum FaceIDCodingKeys: String, CodingKey {
        case faceID, faceId, FaceID, empFaceID, empFaceId, EmpFaceID
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let faceContainer = try decoder.container(keyedBy: FaceIDCodingKeys.self)
        code = container.decodeLossyInt(forKey: .code)
        success = container.decodeLossyBool(forKey: .success)
        message = try container.decodeIfPresent(String.self, forKey: .message)
        token = try container.decodeIfPresent(String.self, forKey: .token)
        accessToken = try container.decodeIfPresent(String.self, forKey: .accessToken)
        refreshToken = try container.decodeIfPresent(String.self, forKey: .refreshToken)
        expiresIn = container.decodeLossyInt(forKey: .expiresIn)
        compID = container.decodeLossyInt(forKey: .compID)
        compName = try container.decodeIfPresent(String.self, forKey: .compName)
        empCode = container.decodeLossyString(forKey: .empCode)
        userID = container.decodeLossyString(forKey: .userID)
        unitCode = container.decodeLossyInt(forKey: .unitCode)
        latitude = container.decodeLossyDouble(forKey: .latitude)
        longitude = container.decodeLossyDouble(forKey: .longitude)
        location = try container.decodeIfPresent(String.self, forKey: .location)
        faceID = faceContainer.decodeFirstPresentString(forKeys: [.faceID, .faceId, .FaceID, .empFaceID, .empFaceId, .EmpFaceID])
        data = try container.decodeIfPresent(CompanyDatabaseData.self, forKey: .data)
    }

    /// Returns the non-empty JWT token regardless of root vs nested `data` placement.
    public var resolvedToken: String? {
        let candidates = [token, accessToken, data?.token, data?.accessToken]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    /// Returns the optional refresh token regardless of root vs nested `data` placement.
    public var resolvedRefreshToken: String? {
        let candidates = [refreshToken, data?.refreshToken]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    /// Returns the response message from the root or nested `data.responseMessage`.
    public var resolvedMessage: String? {
        let candidates = [message, data?.responseMessage]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    /// Computes token expiration date if `expiresIn` (seconds) is supplied by the server.
    public var resolvedExpirationDate: Date? {
        guard let seconds = expiresIn ?? data?.expiresIn, seconds > 0 else {
            return nil
        }
        return Date().addingTimeInterval(TimeInterval(seconds))
    }

    /// Validates business-level success (`success != false` and HTTP/API `code` in 200...299 if provided).
    public var isBusinessSuccess: Bool {
        if success == false {
            return false
        }
        if let code = code, !(200...299).contains(code) {
            return false
        }
        return true
    }

    public func resolvedCompID(fallback: Int) -> Int {
        return data?.compID ?? compID ?? fallback
    }

    public func resolvedCompName(fallback: String?) -> String? {
        let candidates = [data?.compName, data?.companyName, compName, fallback]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    public func resolvedEmpCode(fallback: String) -> String {
        let candidates = [data?.empCode, empCode, fallback]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? fallback
    }

    public func resolvedUserID(fallback: String?) -> String? {
        let candidates = [data?.userID, userID, fallback]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    public var resolvedUnitCode: Int? {
        return data?.unitCode ?? unitCode
    }

    public var resolvedLatitude: Double? {
        return data?.latitude ?? latitude
    }

    public var resolvedLongitude: Double? {
        return data?.longitude ?? longitude
    }

    public var resolvedLocation: String? {
        let candidates = [data?.location, location]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    public var resolvedFaceID: String? {
        let candidates = [data?.faceID, faceID]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}

public struct CompanyDatabaseData: Codable, Equatable {
    public let id: Int?
    public let userID: String?
    public let firstName: String?
    public let gender: String?
    public let empCode: String?
    public let type: String?
    public let status: Int?
    public let compID: Int?
    public let compName: String?
    public let companyName: String?
    public let compLogo: String?
    public let branchCode: String?
    public let regionCode: String?
    public let unitCode: Int?
    public let latitude: Double?
    public let longitude: Double?
    public let location: String?
    public let faceID: String?
    public let essModuleAccess: String?
    public let databaseName: String?
    public let responseCode: String?
    public let responseMessage: String?
    public let token: String?
    public let accessToken: String?
    public let refreshToken: String?
    public let expiresIn: Int?

    public init(
        id: Int? = nil,
        userID: String? = nil,
        firstName: String? = nil,
        gender: String? = nil,
        empCode: String? = nil,
        type: String? = nil,
        status: Int? = nil,
        compID: Int? = nil,
        compName: String? = nil,
        companyName: String? = nil,
        compLogo: String? = nil,
        branchCode: String? = nil,
        regionCode: String? = nil,
        unitCode: Int? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        location: String? = nil,
        faceID: String? = nil,
        essModuleAccess: String? = nil,
        databaseName: String? = nil,
        responseCode: String? = nil,
        responseMessage: String? = nil,
        token: String? = nil,
        accessToken: String? = nil,
        refreshToken: String? = nil,
        expiresIn: Int? = nil
    ) {
        self.id = id
        self.userID = userID
        self.firstName = firstName
        self.gender = gender
        self.empCode = empCode
        self.type = type
        self.status = status
        self.compID = compID
        self.compName = compName
        self.companyName = companyName
        self.compLogo = compLogo
        self.branchCode = branchCode
        self.regionCode = regionCode
        self.unitCode = unitCode
        self.latitude = latitude
        self.longitude = longitude
        self.location = location
        self.faceID = faceID
        self.essModuleAccess = essModuleAccess
        self.databaseName = databaseName
        self.responseCode = responseCode
        self.responseMessage = responseMessage
        self.token = token
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresIn = expiresIn
    }

    enum CodingKeys: String, CodingKey {
        case id, userID, firstName, gender, empCode, type, status
        case compID, compName, companyName, compLogo, branchCode, regionCode, unitCode, latitude, longitude, location
        case essModuleAccess, databaseName, responseCode, responseMessage
        case token, accessToken, refreshToken, expiresIn
    }

    private enum FaceIDCodingKeys: String, CodingKey {
        case faceID, faceId, FaceID, empFaceID, empFaceId, EmpFaceID
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let faceContainer = try decoder.container(keyedBy: FaceIDCodingKeys.self)
        id = container.decodeLossyInt(forKey: .id)
        userID = container.decodeLossyString(forKey: .userID)
        firstName = try container.decodeIfPresent(String.self, forKey: .firstName)
        gender = try container.decodeIfPresent(String.self, forKey: .gender)
        empCode = container.decodeLossyString(forKey: .empCode)
        type = try container.decodeIfPresent(String.self, forKey: .type)
        status = container.decodeLossyInt(forKey: .status)
        compID = container.decodeLossyInt(forKey: .compID)
        compName = try container.decodeIfPresent(String.self, forKey: .compName)
        companyName = try container.decodeIfPresent(String.self, forKey: .companyName)
        compLogo = try container.decodeIfPresent(String.self, forKey: .compLogo)
        branchCode = try container.decodeIfPresent(String.self, forKey: .branchCode)
        regionCode = try container.decodeIfPresent(String.self, forKey: .regionCode)
        unitCode = container.decodeLossyInt(forKey: .unitCode)
        latitude = container.decodeLossyDouble(forKey: .latitude)
        longitude = container.decodeLossyDouble(forKey: .longitude)
        location = try container.decodeIfPresent(String.self, forKey: .location)
        faceID = faceContainer.decodeFirstPresentString(forKeys: [.faceID, .faceId, .FaceID, .empFaceID, .empFaceId, .EmpFaceID])
        essModuleAccess = try container.decodeIfPresent(String.self, forKey: .essModuleAccess)
        databaseName = try container.decodeIfPresent(String.self, forKey: .databaseName)
        responseCode = container.decodeLossyString(forKey: .responseCode)
        responseMessage = try container.decodeIfPresent(String.self, forKey: .responseMessage)
        token = try container.decodeIfPresent(String.self, forKey: .token)
        accessToken = try container.decodeIfPresent(String.self, forKey: .accessToken)
        refreshToken = try container.decodeIfPresent(String.self, forKey: .refreshToken)
        expiresIn = container.decodeLossyInt(forKey: .expiresIn)
    }
}

private extension KeyedDecodingContainer {
    func decodeFirstPresentString(forKeys keys: [Key]) -> String? {
        for key in keys {
            if let value = decodeLossyString(forKey: key)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !value.isEmpty {
                return value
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
        return nil
    }

    func decodeLossyInt(forKey key: Key) -> Int? {
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return intValue
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key),
           let parsed = Int(stringValue.trimmingCharacters(in: .whitespacesAndNewlines)) {
            return parsed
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
            return doubleValue.isFinite ? doubleValue : nil
        }
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return Double(intValue)
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            let trimmed = stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty,
               trimmed.lowercased() != "null",
               let parsed = Double(trimmed),
               parsed.isFinite {
                return parsed
            }
        }
        return nil
    }
}
