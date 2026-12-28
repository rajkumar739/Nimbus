//
//  LoginViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 09/12/26.
//

import UIKit

// MARK: - Protocol Definition

public protocol LoginViewModelProtocol: AnyObject {
    var userID: String { get }
    var password: String { get }
    var isRememberMeSelected: Bool { get }
    var isLoading: Bool { get }

    // Bindings
    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }
    var onRememberMeChanged: ((Bool) -> Void)? { get set }
    var onLoginSuccess: ((LoginResponse) -> Void)? { get set }

    // Actions
    func loadRememberedUserID() -> String?
    func loadRememberedPassword() -> String?
    func updateUserID(_ value: String)
    func updatePassword(_ value: String)
    func toggleRememberMe()
    func login(userID: String, password: String)
}

// MARK: - Concrete Implementation

public final class LoginViewModel: LoginViewModelProtocol {

    // MARK: - Dependencies

    private let loginService: LoginServiceProtocol
    private let sessionManager: SessionManagerProtocol
    private let keychain: KeychainStorageProtocol
    private let userDefaults: UserDefaults
    private let deviceType: String
    private let deviceIdentifierProvider: () -> String

    // MARK: - Properties

    public private(set) var userID: String = ""
    public private(set) var password: String = ""

    public private(set) var isRememberMeSelected: Bool = true {
        didSet {
            onRememberMeChanged?(isRememberMeSelected)
        }
    }

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?
    public var onRememberMeChanged: ((Bool) -> Void)?
    public var onLoginSuccess: ((LoginResponse) -> Void)?

    // MARK: - Initialization

    public init(
        loginService: LoginServiceProtocol = LoginService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared,
        keychain: KeychainStorageProtocol = KeychainManager.shared,
        userDefaults: UserDefaults = .standard,
        deviceType: String = "ios",
        deviceIdentifierProvider: (() -> String)? = nil
    ) {
        self.loginService = loginService
        self.sessionManager = sessionManager
        self.keychain = keychain
        self.userDefaults = userDefaults
        self.deviceType = deviceType
        self.deviceIdentifierProvider = deviceIdentifierProvider ?? {
            UIDevice.current.identifierForVendor?.uuidString ?? "ios_device_identifier"
        }
    }

    // MARK: - User Intent Actions

    public func loadRememberedUserID() -> String? {
        guard let savedID = userDefaults.string(forKey: AppConstants.SessionKeys.rememberedUserID), !savedID.isEmpty else {
            return nil
        }
        userID = savedID
        return savedID
    }

    public func loadRememberedPassword() -> String? {
        guard let savedPassword = keychain.retrieve(for: AppConstants.SessionKeys.rememberedPassword),
              !savedPassword.isEmpty else {
            return nil
        }
        password = savedPassword
        return savedPassword
    }

    public func updateUserID(_ value: String) {
        userID = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func updatePassword(_ value: String) {
        password = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func toggleRememberMe() {
        isRememberMeSelected.toggle()
        if !isRememberMeSelected {
            clearRememberedCredentials()
        }
    }

    public func login(userID: String, password: String) {
        guard !isLoading else { return }

        let trimmedUserID = userID.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedUserID.isEmpty else {
            onErrorOccurred?("Missing User ID", "Please enter your User ID.")
            return
        }

        guard !trimmedPassword.isEmpty else {
            onErrorOccurred?("Missing Password", "Please enter your password.")
            return
        }

        self.userID = trimmedUserID
        self.password = trimmedPassword
        if !isRememberMeSelected {
            clearRememberedCredentials()
        }

        let identifier = deviceIdentifierProvider()
        let savedPushToken = userDefaults.string(forKey: AppConstants.SessionKeys.deviceToken)
        let resolvedDeviceToken = (savedPushToken?.isEmpty == false) ? savedPushToken! : identifier

        let request = LoginRequest(
            userId: trimmedUserID,
            password: trimmedPassword,
            deviceToken: resolvedDeviceToken,
            deviceType: deviceType,
            imei: identifier
        )

        isLoading = true

        loginService.login(request: request) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                if response.success == false {
                    let message = response.message ?? "Unable to sign in. Please try again."
                    self.onErrorOccurred?("Login Failed", message)
                    return
                }

                self.persistRememberedCredentials(userID: trimmedUserID, password: trimmedPassword)
                self.sessionManager.saveLoginSession(from: response)
                self.onLoginSuccess?(response)

            case .failure(let error):
                self.onErrorOccurred?("Login Failed", error.localizedDescription)
            }
        }
    }

    // MARK: - Private Helpers

    private func persistRememberedCredentials(userID: String, password: String) {
        if isRememberMeSelected {
            userDefaults.set(userID, forKey: AppConstants.SessionKeys.rememberedUserID)
            keychain.save(password, for: AppConstants.SessionKeys.rememberedPassword)
        } else {
            clearRememberedCredentials()
        }
    }

    private func clearRememberedCredentials() {
        userDefaults.removeObject(forKey: AppConstants.SessionKeys.rememberedUserID)
        keychain.delete(for: AppConstants.SessionKeys.rememberedPassword)
    }
}
