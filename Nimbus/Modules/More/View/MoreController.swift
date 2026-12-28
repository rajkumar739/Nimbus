//
//  MoreController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import UIKit

class MoreController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var tblView: UITableView!

    // MARK: - Types

    private enum MoreItem {
        case profileHeader(name: String, subtitle: String, initials: String)
        case profile
        case updateUnit
        case faceRegistration(isRegistered: Bool)
        case logout
    }

    // MARK: - Properties

    private let viewModel: MoreViewModelProtocol = MoreViewModel()
    private var loadingHUD: LoadingView?
    var onFaceRegistrationTap: (() -> Void)?

    private var items: [MoreItem] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        bindViewModel()
        reloadItems()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
    }

    private func setupTableView() {
        tblView.backgroundColor = .clear
        tblView.separatorStyle = .none
        tblView.showsVerticalScrollIndicator = false
        tblView.rowHeight = UITableView.automaticDimension
        tblView.estimatedRowHeight = 96
        tblView.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: 24, right: 0)
        tblView.delegate = self
        tblView.dataSource = self
    }

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.tblView.isUserInteractionEnabled = !isLoading
            if isLoading {
                self.showLoading(message: "Logging out...")
            } else {
                self.hideLoading()
            }
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }

        viewModel.onLogoutSuccess = { [weak self] in
            self?.navigateToLogin()
        }
    }

    private func reloadItems() {
        items = [
            .profileHeader(
                name: viewModel.employeeName,
                subtitle: viewModel.employeeSubtitle,
                initials: viewModel.employeeInitials
            ),
            .profile,
            .updateUnit,
            .faceRegistration(isRegistered: viewModel.isFaceRegistered),
            .logout
        ]
        tblView.reloadData()
    }

    // MARK: - Navigation & Actions

    private func handleProfileTap() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let profileVC = targetStoryboard.instantiateViewController(
            withIdentifier: "ProfileController"
        ) as? ProfileController else {
            return
        }

        if let navigationController = navigationController {
            navigationController.pushViewController(profileVC, animated: true)
        } else {
            profileVC.modalPresentationStyle = .fullScreen
            present(profileVC, animated: true)
        }
    }

    private func handleUpdateUnitTap() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let updateUnitVC = targetStoryboard.instantiateViewController(
            withIdentifier: "UpdateUnitController"
        ) as? UpdateUnitController else {
            return
        }

        if let navigationController = navigationController {
            navigationController.pushViewController(updateUnitVC, animated: true)
        } else {
            updateUnitVC.modalPresentationStyle = .fullScreen
            present(updateUnitVC, animated: true)
        }
    }

    private func handleFaceRegistrationTap() {
        if let onFaceRegistrationTap = onFaceRegistrationTap {
            onFaceRegistrationTap()
            return
        }

        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let registrationVC = targetStoryboard.instantiateViewController(
            withIdentifier: "RegistrationController"
        ) as? RegistrationController else {
            return
        }

        if let navigationController = navigationController {
            navigationController.pushViewController(registrationVC, animated: true)
        } else {
            registrationVC.modalPresentationStyle = .fullScreen
            present(registrationVC, animated: true)
        }
    }

    private func handleLogoutTap() {
        let alert = UIAlertController(
            title: "Log Out",
            message: "Are you sure you want to log out?",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Log Out", style: .destructive) { [weak self] _ in
            self?.viewModel.logout()
        })
        present(alert, animated: true)
    }

    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(
            withIdentifier: "LoginController"
        ) as? LoginController else {
            return
        }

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

    private func showLoading(message: String) {
        if loadingHUD == nil {
            let hud = LoadingView(message: message)
            view.addSubview(hud)
            hud.pinToEdges(of: view)
            hud.start()
            loadingHUD = hud
        }
    }

    private func hideLoading() {
        loadingHUD?.stop()
        loadingHUD = nil
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension MoreController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: MoreTableViewCell.reuseIdentifier,
            for: indexPath
        ) as? MoreTableViewCell else {
            return UITableViewCell()
        }

        switch items[indexPath.row] {
        case .profileHeader(let name, let subtitle, let initials):
            cell.configure(
                title: name,
                subtitle: subtitle,
                style: .profileHeader(initials: initials)
            )

        case .profile:
            cell.configure(
                title: "Profile",
                subtitle: "Personal details and documents",
                style: .action(
                    iconName: "profile_icon",
                    iconTint: AppColors.royalBlue,
                    iconBackground: AppColors.tealTint,
                    titleColor: AppColors.textPrimary,
                    showArrow: true
                )
            )

        case .updateUnit:
            cell.configure(
                title: "Update unit",
                subtitle: "Verify unit code and update location",
                style: .action(
                    iconName: "mappin.and.ellipse",
                    iconTint: AppColors.royalBlue,
                    iconBackground: AppColors.tealTint,
                    titleColor: AppColors.textPrimary,
                    showArrow: true
                )
            )

        case .faceRegistration(let isRegistered):
            cell.configure(
                title: "Face registration",
                subtitle: "Verify attendance with your face",
                style: .faceRegistration(
                    iconName: "face",
                    isRegistered: isRegistered
                )
            )

        case .logout:
            cell.configure(
                title: "Log out",
                subtitle: "Sign out of NIMBUS",
                style: .action(
                    iconName: "logout",
                    iconTint: AppColors.highText,
                    iconBackground: AppColors.highBackground,
                    titleColor: AppColors.highText,
                    showArrow: true
                )
            )
        }

        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        switch items[indexPath.row] {
        case .profileHeader:
            break
        case .profile:
            handleProfileTap()
        case .updateUnit:
            handleUpdateUnitTap()
        case .faceRegistration:
            handleFaceRegistrationTap()
        case .logout:
            handleLogoutTap()
        }
    }
}
