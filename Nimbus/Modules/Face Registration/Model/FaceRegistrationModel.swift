//
//  FaceRegistrationModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation

// MARK: - Face Registration Request

public struct FaceRegistrationRequest: Codable, Equatable {
    public let empCode: String
    public let type: String
    public let empFaceID: String

    public init(
        empCode: String,
        type: String = "FACE",
        empFaceID: String
    ) {
        self.empCode = empCode
        self.type = type
        self.empFaceID = empFaceID
    }
}

// MARK: - Face Registration Response

public struct FaceRegistrationResponse: Codable, Equatable {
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
