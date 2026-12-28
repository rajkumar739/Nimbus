//
//  SceneDelegate.swift
//  Nimbus
//
//  Created by Canticle Technologies on 25/11/26.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    private var sessionExpiredObserver: NSObjectProtocol?
    private var isHandlingSessionExpiry = false

    deinit {
        if let observer = sessionExpiredObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let _ = (scene as? UIWindowScene) else { return }
        registerSessionExpiryObserver()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
    }

    func sceneWillResignActive(_ scene: UIScene) {
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
    }

    // MARK: - Global Session Expiry Handling

    private func registerSessionExpiryObserver() {
        guard sessionExpiredObserver == nil else { return }
        sessionExpiredObserver = NotificationCenter.default.addObserver(
            forName: SessionManager.sessionDidExpireNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let reason = notification.userInfo?[SessionManager.sessionExpiredReasonUserInfoKey] as? String
            self?.handleSessionExpired(message: reason ?? AppConstants.Strings.sessionExpiredMessage)
        }
    }

    private func handleSessionExpired(message: String) {
        guard !isHandlingSessionExpiry,
              let rootVC = window?.rootViewController else {
            return
        }

        let topVC = rootVC.topMostViewController()
        // Pre-login screens manage their own auth errors directly.
        if topVC is LoginController || topVC is SplashController || topVC is CompanyListController {
            return
        }

        isHandlingSessionExpiry = true
        topVC.showAlert(
            title: AppConstants.Strings.sessionExpiredTitle,
            message: message
        ) { [weak self] in
            self?.transitionToLogin()
            self?.isHandlingSessionExpiry = false
        }
    }

    private func transitionToLogin() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = storyboard.instantiateViewController(
            withIdentifier: "LoginController"
        ) as? LoginController else {
            return
        }

        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)

        if let window = window {
            UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve) {
                window.rootViewController = navController
            }
            window.makeKeyAndVisible()
        }
    }
}
