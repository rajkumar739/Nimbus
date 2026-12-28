//
//  SplashController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 08/12/26.
//

import UIKit

class SplashController: UIViewController {
    
    @IBOutlet weak var viewGardient: UIView!
    @IBOutlet weak var progressControl: UIPageControl!

    private let viewModel: SplashViewModelProtocol = SplashViewModel()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        progressControl.currentPage = 0
        progressControl.isUserInteractionEnabled = false
        bindViewModel()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        viewModel.startSplash(totalPages: progressControl.numberOfPages)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.stopSplash()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        viewGardient.addNimbusGradient()
    }

    // MARK: - ViewModel Binding

    private func bindViewModel() {
        viewModel.onProgressUpdated = { [weak self] page in
            self?.progressControl.currentPage = page
        }

        viewModel.onForceUpdateRequired = { [weak self] message, updateURLString in
            self?.showForceUpdateAlert(message: message, updateURLString: updateURLString)
        }

        viewModel.onErrorOccurred = { [weak self] message in
            self?.showVersionErrorAlert(message: message)
        }

        viewModel.onNavigateToLogin = { [weak self] in
            self?.navigateToLogin()
        }
    }

    // MARK: - Alerts & Navigation

    private func showForceUpdateAlert(message: String, updateURLString: String?) {
        let alert = UIAlertController(title: "Update Required", message: message, preferredStyle: .alert)
        if let urlString = updateURLString, let url = URL(string: urlString) {
            alert.addAction(UIAlertAction(title: "Update", style: .default) { _ in
                UIApplication.shared.open(url)
            })
        } else {
            alert.addAction(UIAlertAction(title: "OK", style: .default))
        }
        present(alert, animated: true)
    }

    private func showVersionErrorAlert(message: String) {
        let alert = UIAlertController(title: "Version Check Failed", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Retry", style: .default) { [weak self] _ in
            self?.viewModel.retryAppVersionCheck()
        })
        alert.addAction(UIAlertAction(title: "Continue", style: .cancel) { [weak self] _ in
            self?.viewModel.proceedToLogin()
        })
        present(alert, animated: true)
    }

    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else {return}

        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)

        let window = view.window ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }

        if let window = window {
            UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve) {
                window.rootViewController = navController
            }
            window.makeKeyAndVisible()
        } else {
            navController.modalPresentationStyle = .fullScreen
            present(navController, animated: true)
        }
    }
    
}
