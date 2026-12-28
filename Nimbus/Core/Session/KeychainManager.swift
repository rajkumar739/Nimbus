//
//  KeychainManager.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation
import Security

/// Abstraction for secure Keychain string storage to support dependency injection and testing.
public protocol KeychainStorageProtocol: AnyObject {
    @discardableResult
    func save(_ value: String, for key: String) -> Bool
    func retrieve(for key: String) -> String?
    @discardableResult
    func delete(for key: String) -> Bool
    @discardableResult
    func clearAll() -> Bool
}

/// Thread-safe wrapper around iOS Keychain Services for sensitive credentials such as JWT tokens.
public final class KeychainManager: KeychainStorageProtocol {

    public static let shared = KeychainManager()

    private let service: String
    private let lock = NSLock()

    public init(service: String = Bundle.main.bundleIdentifier ?? "com.canticle.Nimbus") {
        self.service = service
    }

    @discardableResult
    public func save(_ value: String, for key: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }

        lock.lock()
        defer { lock.unlock() }

        let baseQuery = baseQueryDictionary(for: key)
        let attributesToUpdate: [String: Any] = [
            kSecValueData as String: data
        ]

        let updateStatus = SecItemUpdate(baseQuery as CFDictionary, attributesToUpdate as CFDictionary)
        if updateStatus == errSecSuccess {
            return true
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            return addStatus == errSecSuccess
        }

        // Fallback: delete and re-add if update failed unexpectedly
        SecItemDelete(baseQuery as CFDictionary)
        var addQuery = baseQuery
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(addQuery as CFDictionary, nil) == errSecSuccess
    }

    public func retrieve(for key: String) -> String? {
        lock.lock()
        defer { lock.unlock() }

        var query = baseQueryDictionary(for: key)
        query[kSecReturnData as String] = kCFBooleanTrue
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }

        return string
    }

    @discardableResult
    public func delete(for key: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }

        let query = baseQueryDictionary(for: key)
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    @discardableResult
    public func clearAll() -> Bool {
        lock.lock()
        defer { lock.unlock() }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    private func baseQueryDictionary(for key: String) -> [String: Any] {
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
    }
}
