//
//  BankDetailModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Employee Bank Details API Response

public struct EmployeeBankDetailsResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: EmployeeBankDetailsData?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: EmployeeBankDetailsData? = nil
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

// MARK: - Employee Bank Details Data (Used Parameters Only)

public struct EmployeeBankDetailsData: Codable, Equatable {
    public let payMode: String?
    public let bankName: String?
    public let accountNumber: String?
    public let ifscCode: String?
    public let accountHolderName: String?

    public init(
        payMode: String? = nil,
        bankName: String? = nil,
        accountNumber: String? = nil,
        ifscCode: String? = nil,
        accountHolderName: String? = nil
    ) {
        self.payMode = payMode
        self.bankName = bankName
        self.accountNumber = accountNumber
        self.ifscCode = ifscCode
        self.accountHolderName = accountHolderName
    }

    enum CodingKeys: String, CodingKey {
        case payMode
        case bankName = "bankname"
        // NetworkManager uses `.convertFromSnakeCase`, which maps "card_AccNo" -> "cardAccno".
        case accountNumber = "cardAccno"
        case ifscCode = "ifScode"
    }

    private enum RawCodingKeys: String, CodingKey {
        case accountNumber = "card_AccNo"
    }

    private enum HolderNameCodingKeys: String, CodingKey {
        case accountHolderName
        case accHolderName
        case holderName
        case nameAsPerBank
        case beneficiaryName
        case accountName
        case empName
        case EMPNAME
        case empname
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let holderContainer = try decoder.container(keyedBy: HolderNameCodingKeys.self)
        payMode = try container.decodeIfPresent(String.self, forKey: .payMode)
        bankName = try container.decodeIfPresent(String.self, forKey: .bankName)
        ifscCode = try container.decodeIfPresent(String.self, forKey: .ifscCode)

        if let convertedAccountNumber = container.decodeLossyString(forKey: .accountNumber) {
            accountNumber = convertedAccountNumber
        } else {
            let rawContainer = try decoder.container(keyedBy: RawCodingKeys.self)
            accountNumber = rawContainer.decodeLossyString(forKey: .accountNumber)
        }

        accountHolderName = holderContainer.decodeFirstPresentString(forKeys: [
            .accountHolderName,
            .accHolderName,
            .holderName,
            .nameAsPerBank,
            .beneficiaryName,
            .accountName,
            .empName,
            .EMPNAME,
            .empname
        ])
    }
}

// MARK: - UI Display Model

public struct BankDetailDisplayModel: Equatable {
    public let payMode: String
    public let bankName: String
    public let accountNumber: String
    public let ifscCode: String

    public init(
        payMode: String,
        bankName: String,
        accountNumber: String,
        ifscCode: String
    ) {
        self.payMode = payMode
        self.bankName = bankName
        self.accountNumber = accountNumber
        self.ifscCode = ifscCode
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

    func decodeFirstPresentString(forKeys keys: [Key]) -> String? {
        for key in keys {
            if let value = decodeLossyString(forKey: key)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !value.isEmpty {
                return value
            }
        }
        return nil
    }
}
