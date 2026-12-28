//
//  SessionManager.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

/// Represents the active authenticated company and user session metadata.
public struct CompanySession: Equatable {
    public let compID: Int
    public let compName: String?
    public let empCode: String
    public let userID: String?
    public let employeeName: String?
    public let gender: String?
    public let employeeRole: String?
    public let branchCode: String?
    public let regionCode: String?
    public let compLogo: String?
    public let essModuleAccess: String?
    public let unitCode: Int?
    public let unitLatitude: Double?
    public let unitLongitude: Double?
    public let unitLocation: String?
    public let faceID: String?
    public let tokenExpiresAt: Date?

    public init(
        compID: Int,
        compName: String? = nil,
        empCode: String,
        userID: String? = nil,
        employeeName: String? = nil,
        gender: String? = nil,
        employeeRole: String? = nil,
        branchCode: String? = nil,
        regionCode: String? = nil,
        compLogo: String? = nil,
        essModuleAccess: String? = nil,
        unitCode: Int? = nil,
        unitLatitude: Double? = nil,
        unitLongitude: Double? = nil,
        unitLocation: String? = nil,
        faceID: String? = nil,
        tokenExpiresAt: Date? = nil
    ) {
        self.compID = compID
        self.compName = compName
        self.empCode = empCode
        self.userID = userID
        self.employeeName = employeeName
        self.gender = gender
        self.employeeRole = employeeRole
        self.branchCode = branchCode
        self.regionCode = regionCode
        self.compLogo = compLogo
        self.essModuleAccess = essModuleAccess
        self.unitCode = unitCode
        self.unitLatitude = unitLatitude
        self.unitLongitude = unitLongitude
        self.unitLocation = unitLocation
        self.faceID = faceID
        self.tokenExpiresAt = tokenExpiresAt
    }
}

/// Centralized session manager protocol for Keychain JWT storage and company/user state.
public protocol SessionManagerProtocol: AnyObject {
    var authToken: String? { get }
    var refreshToken: String? { get }
    var compID: Int? { get }
    var compName: String? { get }
    var empCode: String? { get }
    var userID: String? { get }
    var employeeName: String? { get }
    var gender: String? { get }
    var employeeRole: String? { get }
    var branchCode: String? { get }
    var regionCode: String? { get }
    var compLogo: String? { get }
    var essModuleAccess: String? { get }
    var unitCode: Int? { get }
    var unitLatitude: Double? { get }
    var unitLongitude: Double? { get }
    var unitLocation: String? { get }
    var faceID: String? { get }
    var tokenExpiresAt: Date? { get }
    var currentSession: CompanySession? { get }
    var isTokenExpired: Bool { get }
    var hasValidSession: Bool { get }

    func saveLoginSession(from response: LoginResponse)
    func saveCompanySession(token: String, refreshToken: String?, session: CompanySession)
    func updateFaceID(_ faceID: String?)
    func handleUnauthorizedSession(reason: String?)
    func clearSession()
}

public extension SessionManagerProtocol {
    func saveCompanySession(token: String, session: CompanySession) {
        saveCompanySession(token: token, refreshToken: nil, session: session)
    }

    func handleUnauthorizedSession() {
        handleUnauthorizedSession(reason: nil)
    }
}

/// Thread-safe singleton managing JWT tokens in Keychain and active company/user session in UserDefaults.
public final class SessionManager: SessionManagerProtocol {

    public static let shared = SessionManager()

    /// Posted on the main thread whenever a 401 unauthorized response or expired token invalidates an active session.
    public static let sessionDidExpireNotification = Notification.Name("Nimbus.SessionDidExpireNotification")
    public static let sessionExpiredReasonUserInfoKey = "reason"

    private let keychain: KeychainStorageProtocol
    private let userDefaults: UserDefaults
    private let lock = NSLock()
    private var didNotifyExpiryForCurrentSession = false

    public init(
        keychain: KeychainStorageProtocol = KeychainManager.shared,
        userDefaults: UserDefaults = .standard
    ) {
        self.keychain = keychain
        self.userDefaults = userDefaults
    }

    // MARK: - Token Accessors (Keychain)

    public var authToken: String? {
        guard let token = keychain.retrieve(for: AppConstants.SessionKeys.authToken)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !token.isEmpty else {
            return nil
        }
        return token
    }

    public var refreshToken: String? {
        guard let token = keychain.retrieve(for: AppConstants.SessionKeys.refreshToken)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !token.isEmpty else {
            return nil
        }
        return token
    }

    // MARK: - Session Metadata Accessors (UserDefaults)

    public var compID: Int? {
        guard userDefaults.object(forKey: AppConstants.SessionKeys.compID) != nil else {
            return nil
        }
        return userDefaults.integer(forKey: AppConstants.SessionKeys.compID)
    }

    public var compName: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.compName)
    }

    public var empCode: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.empCode)
    }

    public var userID: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.userID)
    }

    public var employeeName: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.employeeName)
    }

    public var gender: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.employeeGender)
    }

    public var employeeRole: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.employeeRole)
    }

    public var branchCode: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.branchCode)
    }

    public var regionCode: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.regionCode)
    }

    public var compLogo: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.compLogo)
    }

    public var essModuleAccess: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.essModuleAccess)
    }

    public var unitCode: Int? {
        guard userDefaults.object(forKey: AppConstants.SessionKeys.unitCode) != nil else {
            return nil
        }
        return userDefaults.integer(forKey: AppConstants.SessionKeys.unitCode)
    }

    public var unitLatitude: Double? {
        guard userDefaults.object(forKey: AppConstants.SessionKeys.unitLatitude) != nil else {
            return nil
        }
        return userDefaults.double(forKey: AppConstants.SessionKeys.unitLatitude)
    }

    public var unitLongitude: Double? {
        guard userDefaults.object(forKey: AppConstants.SessionKeys.unitLongitude) != nil else {
            return nil
        }
        return userDefaults.double(forKey: AppConstants.SessionKeys.unitLongitude)
    }

    public var unitLocation: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.unitLocation)
    }

    public var faceID: String? {
        nonEmptyString(forKey: AppConstants.SessionKeys.faceID)
    }

    public var tokenExpiresAt: Date? {
        if let timestamp = userDefaults.object(forKey: AppConstants.SessionKeys.tokenExpiresAt) as? TimeInterval {
            return Date(timeIntervalSince1970: timestamp)
        }
        if let token = authToken {
            return JWTPayloadDecoder.expirationDate(from: token)
        }
        return nil
    }

    public var currentSession: CompanySession? {
        guard let compID = compID, let empCode = empCode else {
            return nil
        }
        return CompanySession(
            compID: compID,
            compName: compName,
            empCode: empCode,
            userID: userID,
            employeeName: employeeName,
            gender: gender,
            employeeRole: employeeRole,
            branchCode: branchCode,
            regionCode: regionCode,
            compLogo: compLogo,
            essModuleAccess: essModuleAccess,
            unitCode: unitCode,
            unitLatitude: unitLatitude,
            unitLongitude: unitLongitude,
            unitLocation: unitLocation,
            faceID: faceID,
            tokenExpiresAt: tokenExpiresAt
        )
    }

    public var isTokenExpired: Bool {
        guard let token = authToken else {
            return true
        }
        if let expiresAt = tokenExpiresAt ?? JWTPayloadDecoder.expirationDate(from: token) {
            return Date() >= expiresAt
        }
        // If token does not carry an `exp` claim and server did not provide expiry, treat as non-expired until 401.
        return false
    }

    public var hasValidSession: Bool {
        return authToken != nil && !isTokenExpired
    }

    // MARK: - Mutations

    public func saveLoginSession(from response: LoginResponse) {
        lock.lock()
        didNotifyExpiryForCurrentSession = false
        lock.unlock()

        // Ensure legacy plaintext token is removed from UserDefaults
        userDefaults.removeObject(forKey: AppConstants.SessionKeys.authToken)

        if let token = response.resolvedToken?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty {
            keychain.save(token, for: AppConstants.SessionKeys.authToken)
            saveTokenExpiration(from: token, explicitExpiry: nil)
        }

        if let refresh = response.refreshToken ?? response.data?.refreshToken,
           !refresh.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            keychain.save(refresh, for: AppConstants.SessionKeys.refreshToken)
        }

        let data = response.data
        saveOptionalString(data?.empCode, forKey: AppConstants.SessionKeys.empCode)
        saveOptionalString(data?.userID ?? response.user?.userId, forKey: AppConstants.SessionKeys.userID)
        saveOptionalString(data?.firstName ?? response.user?.name, forKey: AppConstants.SessionKeys.employeeName)
        saveOptionalString(data?.gender, forKey: AppConstants.SessionKeys.employeeGender)
        saveOptionalString(data?.type ?? response.user?.role, forKey: AppConstants.SessionKeys.employeeRole)
        saveOptionalString(data?.compName, forKey: AppConstants.SessionKeys.compName)
        saveOptionalString(data?.branchCode, forKey: AppConstants.SessionKeys.branchCode)
        saveOptionalString(data?.regionCode, forKey: AppConstants.SessionKeys.regionCode)
        saveOptionalString(data?.compLogo, forKey: AppConstants.SessionKeys.compLogo)
        saveOptionalString(data?.essModuleAccess, forKey: AppConstants.SessionKeys.essModuleAccess)

        if let compID = data?.compID {
            userDefaults.set(compID, forKey: AppConstants.SessionKeys.compID)
        }
    }

    public func saveCompanySession(token: String, refreshToken: String?, session: CompanySession) {
        let trimmedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedToken.isEmpty else { return }

        lock.lock()
        didNotifyExpiryForCurrentSession = false
        lock.unlock()

        // Remove any legacy plaintext token from UserDefaults and persist JWT securely in Keychain.
        userDefaults.removeObject(forKey: AppConstants.SessionKeys.authToken)
        keychain.save(trimmedToken, for: AppConstants.SessionKeys.authToken)

        if let refresh = refreshToken?.trimmingCharacters(in: .whitespacesAndNewlines), !refresh.isEmpty {
            keychain.save(refresh, for: AppConstants.SessionKeys.refreshToken)
        } else {
            keychain.delete(for: AppConstants.SessionKeys.refreshToken)
        }

        saveTokenExpiration(from: trimmedToken, explicitExpiry: session.tokenExpiresAt)

        userDefaults.set(session.compID, forKey: AppConstants.SessionKeys.compID)
        saveOptionalString(session.compName, forKey: AppConstants.SessionKeys.compName)
        saveOptionalString(session.empCode, forKey: AppConstants.SessionKeys.empCode)
        saveOptionalString(session.userID, forKey: AppConstants.SessionKeys.userID)
        saveOptionalString(session.employeeName, forKey: AppConstants.SessionKeys.employeeName)
        saveOptionalString(session.gender, forKey: AppConstants.SessionKeys.employeeGender)
        saveOptionalString(session.employeeRole, forKey: AppConstants.SessionKeys.employeeRole)
        saveOptionalString(session.branchCode, forKey: AppConstants.SessionKeys.branchCode)
        saveOptionalString(session.regionCode, forKey: AppConstants.SessionKeys.regionCode)
        saveOptionalString(session.compLogo, forKey: AppConstants.SessionKeys.compLogo)
        saveOptionalString(session.essModuleAccess, forKey: AppConstants.SessionKeys.essModuleAccess)
        if let unitCode = session.unitCode {
            userDefaults.set(unitCode, forKey: AppConstants.SessionKeys.unitCode)
        } else {
            userDefaults.removeObject(forKey: AppConstants.SessionKeys.unitCode)
        }
        saveOptionalDouble(session.unitLatitude, forKey: AppConstants.SessionKeys.unitLatitude)
        saveOptionalDouble(session.unitLongitude, forKey: AppConstants.SessionKeys.unitLongitude)
        saveOptionalString(session.unitLocation, forKey: AppConstants.SessionKeys.unitLocation)
        saveOptionalString(session.faceID, forKey: AppConstants.SessionKeys.faceID)
    }

    public func updateFaceID(_ faceID: String?) {
        saveOptionalString(faceID, forKey: AppConstants.SessionKeys.faceID)
    }

    public func handleUnauthorizedSession(reason: String?) {
        let shouldNotify: Bool
        lock.lock()
        shouldNotify = !didNotifyExpiryForCurrentSession
        didNotifyExpiryForCurrentSession = true
        lock.unlock()

        clearSessionDataOnly()

        guard shouldNotify else { return }
        let userInfo: [AnyHashable: Any]? = reason.map { [Self.sessionExpiredReasonUserInfoKey: $0] }
        DispatchQueue.main.async {
            NotificationCenter.default.post(
                name: Self.sessionDidExpireNotification,
                object: self,
                userInfo: userInfo
            )
        }
    }

    public func clearSession() {
        lock.lock()
        didNotifyExpiryForCurrentSession = false
        lock.unlock()

        clearSessionDataOnly()
    }

    // MARK: - Private Helpers

    private func clearSessionDataOnly() {
        keychain.delete(for: AppConstants.SessionKeys.authToken)
        keychain.delete(for: AppConstants.SessionKeys.refreshToken)

        let keysToRemove = [
            AppConstants.SessionKeys.authToken,
            AppConstants.SessionKeys.refreshToken,
            AppConstants.SessionKeys.tokenExpiresAt,
            AppConstants.SessionKeys.compID,
            AppConstants.SessionKeys.compName,
            AppConstants.SessionKeys.empCode,
            AppConstants.SessionKeys.userID,
            AppConstants.SessionKeys.employeeName,
            AppConstants.SessionKeys.employeeGender,
            AppConstants.SessionKeys.employeeRole,
            AppConstants.SessionKeys.branchCode,
            AppConstants.SessionKeys.regionCode,
            AppConstants.SessionKeys.compLogo,
            AppConstants.SessionKeys.essModuleAccess,
            AppConstants.SessionKeys.unitCode,
            AppConstants.SessionKeys.unitLatitude,
            AppConstants.SessionKeys.unitLongitude,
            AppConstants.SessionKeys.unitLocation,
            AppConstants.SessionKeys.faceID
        ]
        keysToRemove.forEach { userDefaults.removeObject(forKey: $0) }
    }

    private func saveTokenExpiration(from token: String, explicitExpiry: Date?) {
        if let expiry = explicitExpiry ?? JWTPayloadDecoder.expirationDate(from: token) {
            userDefaults.set(expiry.timeIntervalSince1970, forKey: AppConstants.SessionKeys.tokenExpiresAt)
        } else {
            userDefaults.removeObject(forKey: AppConstants.SessionKeys.tokenExpiresAt)
        }
    }

    private func saveOptionalString(_ value: String?, forKey key: String) {
        if let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty {
            userDefaults.set(trimmed, forKey: key)
        } else {
            userDefaults.removeObject(forKey: key)
        }
    }

    private func saveOptionalDouble(_ value: Double?, forKey key: String) {
        if let value = value, value.isFinite {
            userDefaults.set(value, forKey: key)
        } else {
            userDefaults.removeObject(forKey: key)
        }
    }

    private func nonEmptyString(forKey key: String) -> String? {
        guard let value = userDefaults.string(forKey: key)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !value.isEmpty else {
            return nil
        }
        return value
    }
}

// MARK: - JWT Payload Decoder

private enum JWTPayloadDecoder {
    static func expirationDate(from jwt: String) -> Date? {
        let segments = jwt.split(separator: ".")
        guard segments.count >= 2 else { return nil }

        var base64 = String(segments[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        let remainder = base64.count % 4
        if remainder > 0 {
            base64.append(String(repeating: "=", count: 4 - remainder))
        }

        guard let data = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        if let expTimestamp = json["exp"] as? TimeInterval {
            return Date(timeIntervalSince1970: expTimestamp)
        }
        if let expInt = json["exp"] as? Int {
            return Date(timeIntervalSince1970: TimeInterval(expInt))
        }
        return nil
    }
}
