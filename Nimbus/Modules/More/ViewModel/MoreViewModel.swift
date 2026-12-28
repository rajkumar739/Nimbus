//
//  MoreViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

public protocol MoreViewModelProtocol: AnyObject {
    var employeeName: String { get }
    var employeeSubtitle: String { get }
    var employeeInitials: String { get }
    var isFaceRegistered: Bool { get }
    var isLoading: Bool { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onLogoutSuccess: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func logout()
}

public final class MoreViewModel: MoreViewModelProtocol {

    private let logoutService: LogoutServiceProtocol
    private let sessionManager: SessionManagerProtocol

    public private(set) var isLoading: Bool = false {
        didSet { onLoadingStateChanged?(isLoading) }
    }

    public var isFaceRegistered: Bool = true

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onLogoutSuccess: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    public init(
        logoutService: LogoutServiceProtocol = LogoutService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        self.logoutService = logoutService
        self.sessionManager = sessionManager
    }

    public var employeeName: String {
        return sessionManager.employeeName ?? "Aarav Sharma"
    }

    public var employeeSubtitle: String {
        let code = sessionManager.empCode
        let role = sessionManager.employeeRole
        switch (code, role) {
        case (let c?, let r?): return "\(c) · \(r)"
        case (let c?, nil): return c
        case (nil, let r?): return r
        case (nil, nil): return "EMP-1042 · Senior Product Designer"
        }
    }

    public var employeeInitials: String {
        let parts = employeeName
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }
        let initials = String(parts).uppercased()
        return initials.isEmpty ? "U" : initials
    }

    public func logout() {
        guard !isLoading else { return }

        guard let empCode = sessionManager.empCode, !empCode.isEmpty else {
            onErrorOccurred?("Log Out Failed", "Employee code is missing.")
            return
        }

        let token = sessionManager.authToken
        isLoading = true

        logoutService.logout(empCode: empCode, token: token) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                if response.success == false {
                    let message = response.resolvedMessage ?? "Unable to log out. Please try again."
                    self.onErrorOccurred?("Log Out Failed", message)
                    return
                }
                self.sessionManager.clearSession()
                self.onLogoutSuccess?()

            case .failure(let error):
                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onLogoutSuccess?()
                } else {
                    self.onErrorOccurred?("Log Out Failed", error.localizedDescription)
                }
            }
        }
    }
}
