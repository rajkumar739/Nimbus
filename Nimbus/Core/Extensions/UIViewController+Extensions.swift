//
//  UIViewController+Extensions.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

private enum LoadingHUDTag {
    static let viewTag = 987654
}

public extension UIViewController {

    /// Dismisses keyboard when tapped anywhere outside active inputs
    func hideKeyboardWhenTappedAround() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    @objc func dismissKeyboard() {
        view.endEditing(true)
    }

    /// Displays a standardized alert banner or dialog
    func showAlert(
        title: String,
        message: String,
        buttonTitle: String = "OK",
        completion: (() -> Void)? = nil
    ) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: buttonTitle, style: .default) { _ in
            completion?()
        })
        present(alert, animated: true)
    }

    /// Displays a standardized `LoadingView` HUD pinned to the controller's view.
    func showLoadingHUD(message: String? = "Loading...") {
        if let existing = view.viewWithTag(LoadingHUDTag.viewTag) as? LoadingView {
            existing.removeFromSuperview()
        }
        let hud = LoadingView(message: message)
        hud.tag = LoadingHUDTag.viewTag
        view.addSubview(hud)
        hud.pinToEdges(of: view)
        hud.start()
    }

    /// Dismisses any active `LoadingView` HUD presented via `showLoadingHUD(message:)`.
    func hideLoadingHUD() {
        guard let hud = view.viewWithTag(LoadingHUDTag.viewTag) as? LoadingView else {
            return
        }
        hud.stop()
    }

    /// Transitions the active key window's rootViewController with a smooth cross-dissolve.
    func setRootViewController(_ rootViewController: UIViewController, duration: TimeInterval = 0.25) {
        let window = view.window ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }

        if let window = window {
            UIView.transition(with: window, duration: duration, options: .transitionCrossDissolve) {
                window.rootViewController = rootViewController
            }
            window.makeKeyAndVisible()
        } else {
            rootViewController.modalPresentationStyle = .fullScreen
            present(rootViewController, animated: true)
        }
    }

    /// Returns the top-most presented or active view controller from this controller.
    func topMostViewController() -> UIViewController {
        if let presented = presentedViewController {
            return presented.topMostViewController()
        }
        if let navigation = self as? UINavigationController,
           let visible = navigation.visibleViewController {
            return visible.topMostViewController()
        }
        if let tabBar = self as? UITabBarController,
           let selected = tabBar.selectedViewController {
            return selected.topMostViewController()
        }
        return self
    }
}
