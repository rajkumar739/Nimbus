//
//  SplashViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 09/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol SplashViewModelProtocol: AnyObject {
    var appVersionResponse: AppVersionResponse? { get }

    // Bindings
    var onProgressUpdated: ((Int) -> Void)? { get set }
    var onAppVersionChecked: ((AppVersionResponse) -> Void)? { get set }
    var onForceUpdateRequired: ((String, String?) -> Void)? { get set }
    var onErrorOccurred: ((String) -> Void)? { get set }
    var onNavigateToLogin: (() -> Void)? { get set }

    // Actions
    func startSplash(totalPages: Int)
    func stopSplash()
    func retryAppVersionCheck()
    func proceedToLogin()
}

// MARK: - Concrete Implementation

public final class SplashViewModel: SplashViewModelProtocol {

    // MARK: - Dependencies

    private let splashService: SplashServiceProtocol
    private let minimumSplashSeconds: Int

    // MARK: - Properties

    public private(set) var appVersionResponse: AppVersionResponse?

    private var splashTimer: Timer?
    private var elapsedSeconds = 0
    private var totalPages = 3
    private var isTimerCompleted = false
    private var isCheckingVersion = false
    private var isVersionCheckCompleted = false
    private var hasNavigated = false
    private var lastResult: Result<AppVersionResponse, NetworkError>?

    // MARK: - Bindings

    public var onProgressUpdated: ((Int) -> Void)?
    public var onAppVersionChecked: ((AppVersionResponse) -> Void)?
    public var onForceUpdateRequired: ((String, String?) -> Void)?
    public var onErrorOccurred: ((String) -> Void)?
    public var onNavigateToLogin: (() -> Void)?

    // MARK: - Initialization

    public init(splashService: SplashServiceProtocol = SplashService(),minimumSplashSeconds: Int = 3) {
        self.splashService = splashService
        self.minimumSplashSeconds = minimumSplashSeconds
    }

    deinit {
        stopSplash()
    }

    // MARK: - Actions

    public func startSplash(totalPages: Int) {
        guard !hasNavigated else { return }

        self.totalPages = max(totalPages, 1)

        if !isVersionCheckCompleted && !isCheckingVersion {
            checkAppVersion()
        }

        if !isTimerCompleted && splashTimer == nil {
            startTimer()
        } else {
            evaluateTransition()
        }
    }

    public func stopSplash() {
        splashTimer?.invalidate()
        splashTimer = nil
    }

    public func retryAppVersionCheck() {
        guard !hasNavigated else { return }
        checkAppVersion()
    }

    public func proceedToLogin() {
        guard !hasNavigated else { return }
        hasNavigated = true
        stopSplash()
        onNavigateToLogin?()
    }

    // MARK: - Private Helpers

    private func startTimer() {
        elapsedSeconds = 0
        onProgressUpdated?(0)

        splashTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.elapsedSeconds += 1

            if self.elapsedSeconds < self.minimumSplashSeconds {
                let page = min(self.elapsedSeconds, self.totalPages - 1)
                self.onProgressUpdated?(page)
            } else {
                self.isTimerCompleted = true
                self.stopSplash()
                self.evaluateTransition()
            }
        }
    }

    private func checkAppVersion() {
        guard !isCheckingVersion else { return }
        isCheckingVersion = true
        isVersionCheckCompleted = false

        splashService.fetchAppVersion { [weak self] result in
            guard let self = self else { return }
            self.isCheckingVersion = false
            self.isVersionCheckCompleted = true
            self.lastResult = result
            self.evaluateTransition()
        }
    }

    private func evaluateTransition() {
        guard isTimerCompleted, isVersionCheckCompleted, !hasNavigated, let result = lastResult else {
            return
        }

        switch result {
        case .success(let response):
            appVersionResponse = response
            onAppVersionChecked?(response)

            if response.success == false {
                let message = response.message ?? "Unable to verify app version. Please try again."
                onErrorOccurred?(message)
                return
            }

            if response.isForceUpdateRequired {
                let message = response.message ?? "A new version of Nimbus is available. Please update to continue."
                onForceUpdateRequired?(message, response.resolvedUpdateURL)
                return
            }

            proceedToLogin()

        case .failure(let error):
            onErrorOccurred?(error.localizedDescription)
        }
    }
}
