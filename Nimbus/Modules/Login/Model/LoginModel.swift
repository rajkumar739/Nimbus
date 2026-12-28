//
//  LoginModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 09/12/26.
//

import Foundation

// MARK: - Login Request

public struct LoginRequest: Codable, Equatable {
    public let userId: String
    public let password: String
    public let deviceToken: String
    public let deviceType: String
    public let imei: String

    public init(
        userId: String,
        password: String,
        deviceToken: String,
        deviceType: String = "ios",
        imei: String) {
        self.userId = userId
        self.password = password
        self.deviceToken = deviceToken
        self.deviceType = deviceType
        self.imei = imei
    }
}

// MARK: - Login Response

public struct LoginResponse: Codable, Equatable {
    public let code: Int?
    public let success: Bool?
    public let message: String?
    public let token: String?
    public let accessToken: String?
    public let refreshToken: String?
    public let user: LoginUser?
    public let data: LoginData?

    public init(
        code: Int? = nil,
        success: Bool? = nil,
        message: String? = nil,
        token: String? = nil,
        accessToken: String? = nil,
        refreshToken: String? = nil,
        user: LoginUser? = nil,
        data: LoginData? = nil
    ) {
        self.code = code
        self.success = success
        self.message = message
        self.token = token
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.user = user
        self.data = data
    }

    /// Returns the auth token regardless of whether the API nests it under `data` or at the root.
    public var resolvedToken: String? {
        return token ?? accessToken ?? data?.token ?? data?.accessToken
    }

    /// Returns the response message from the root or nested `data.responseMessage`.
    public var resolvedMessage: String? {
        return message ?? data?.responseMessage
    }

    /// Returns the list of companies from `data`, or an empty array when absent.
    public var resolvedCompanies: [LoginCompany] {
        return data?.companies ?? []
    }

    /// Returns the authenticated user object regardless of root vs nested `data` placement.
    public var resolvedUser: LoginUser? {
        if let explicitUser = user ?? data?.user {
            return explicitUser
        }
        guard let data = data else { return nil }
        return LoginUser(
            id: data.id.map(String.init),
            userId: data.userID,
            name: data.firstName,
            email: nil,
            role: data.type,
            phoneNumber: nil
        )
    }
}

public struct LoginData: Codable, Equatable {
    public let id: Int?
    public let userID: String?
    public let firstName: String?
    public let gender: String?
    public let empCode: String?
    public let type: String?
    public let status: Int?
    public let compID: Int?
    public let compName: String?
    public let compLogo: String?
    public let branchCode: String?
    public let regionCode: String?
    public let essModuleAccess: String?
    public let companies: [LoginCompany]?
    public let responseCode: String?
    public let responseMessage: String?
    public let token: String?
    public let accessToken: String?
    public let refreshToken: String?
    public let user: LoginUser?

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
        compLogo: String? = nil,
        branchCode: String? = nil,
        regionCode: String? = nil,
        essModuleAccess: String? = nil,
        companies: [LoginCompany]? = nil,
        responseCode: String? = nil,
        responseMessage: String? = nil,
        token: String? = nil,
        accessToken: String? = nil,
        refreshToken: String? = nil,
        user: LoginUser? = nil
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
        self.compLogo = compLogo
        self.branchCode = branchCode
        self.regionCode = regionCode
        self.essModuleAccess = essModuleAccess
        self.companies = companies
        self.responseCode = responseCode
        self.responseMessage = responseMessage
        self.token = token
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.user = user
    }

    /// Splits the comma-separated `branchCode` string into trimmed branch codes.
    public var branchCodes: [String] {
        guard let branchCode = branchCode, !branchCode.isEmpty else { return [] }
        return branchCode
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

public struct LoginCompany: Codable, Equatable, Hashable {
    public let compID: Int?
    public let companyName: String?

    public init(compID: Int? = nil, companyName: String? = nil) {
        self.compID = compID
        self.companyName = companyName
    }
}

public struct LoginUser: Codable, Equatable {
    public let id: String?
    public let userId: String?
    public let name: String?
    public let email: String?
    public let role: String?
    public let phoneNumber: String?

    public init(
        id: String? = nil,
        userId: String? = nil,
        name: String? = nil,
        email: String? = nil,
        role: String? = nil,
        phoneNumber: String? = nil
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.email = email
        self.role = role
        self.phoneNumber = phoneNumber
    }
}
