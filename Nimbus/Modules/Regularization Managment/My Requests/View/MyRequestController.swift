//
//  MyRequestController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import UIKit

class MyRequestController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var lblMonths: UILabel!
    @IBOutlet weak var tblViewRequest: UITableView!
    @IBOutlet weak var btnNewrequest: UIButton!

    // MARK: - ViewModel

    private let viewModel: MyRequestViewModelProtocol = MyRequestViewModel()

    // MARK: - UI Controls

    private let refreshControl = UIRefreshControl()

    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "No regularization requests found."
        label.font = AppFonts.subheadline
        label.textColor = AppColors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        bindViewModel()
        viewModel.loadRequests()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        lblMonths?.setCornerRadius((lblMonths?.bounds.height ?? 30) / 2)
        btnNewrequest?.setCornerRadius(12)
    }

    // MARK: - Setup

    private func setupTableView() {
        tblViewRequest?.delegate = self
        tblViewRequest?.dataSource = self
        tblViewRequest?.separatorStyle = .none
        tblViewRequest?.showsVerticalScrollIndicator = false
        tblViewRequest?.rowHeight = UITableView.automaticDimension
        tblViewRequest?.estimatedRowHeight = 250

        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        tblViewRequest?.refreshControl = refreshControl

        let nib = UINib(nibName: MyRequestTableViewCell.reuseIdentifier, bundle: nil)
        tblViewRequest?.register(nib, forCellReuseIdentifier: MyRequestTableViewCell.reuseIdentifier)
    }

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                if !self.refreshControl.isRefreshing {
                    self.showLoadingHUD(message: "Loading requests...")
                }
            } else {
                self.hideLoadingHUD()
                if self.refreshControl.isRefreshing {
                    self.refreshControl.endRefreshing()
                }
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.refreshUI()
        }

        viewModel.onActionFeedback = { [weak self] title, message in
            self?.presentAlert(title: title, message: message)
        }

        viewModel.onErrorOccurred = { [weak self] title, message, requiresReauthentication in
            guard let self = self else { return }
            self.refreshUI()
            self.showAlert(title: title, message: message) { [weak self] in
                if requiresReauthentication {
                    self?.navigateToLogin()
                }
            }
        }

        viewModel.onNavigateToDetails = { [weak self] detailItem in
            self?.navigateToRequestDetails(with: detailItem)
        }

        viewModel.onNavigateToNewRequest = { [weak self] in
            self?.navigateToNewRegularization()
        }
    }

    // MARK: - UI Updates

    private func refreshUI() {
        lblMonths?.text = viewModel.monthlyCountBadgeText()
        tblViewRequest?.backgroundView = viewModel.isRequestsEmpty ? emptyStateLabel : nil
        tblViewRequest?.reloadData()
    }

    private func presentAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else { return }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }

    private func navigateToRequestDetails(with item: RequestDetailItem) {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let detailVC = targetStoryboard.instantiateViewController(
            withIdentifier: "RequestDetailController"
        ) as? RequestDetailController else { return }

        detailVC.viewModel = RequestDetailViewModel(item: item)
        if let navigationController = navigationController {
            navigationController.pushViewController(detailVC, animated: true)
        } else {
            detailVC.modalPresentationStyle = .fullScreen
            present(detailVC, animated: true)
        }
    }

    private func navigateToNewRegularization() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let newRequestVC = targetStoryboard.instantiateViewController(
            withIdentifier: "NewRegulaizationController"
        ) as? NewRegulaizationController else { return }

        newRequestVC.onRequestSubmitted = { [weak self] formData in
            self?.viewModel.addRequest(from: formData)
            self?.viewModel.loadRequests()
        }

        if let navigationController = navigationController {
            navigationController.pushViewController(newRequestVC, animated: true)
        } else {
            newRequestVC.modalPresentationStyle = .fullScreen
            present(newRequestVC, animated: true)
        }
    }

    // MARK: - Actions

    @objc private func handlePullToRefresh() {
        viewModel.loadRequests()
    }

    @IBAction func btnNewRequestAction(_ sender: Any) {
        viewModel.createNewRequest()
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension MyRequestController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.numberOfRequests()
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let item = viewModel.request(at: indexPath),
        let cell = tableView.dequeueReusableCell(withIdentifier: MyRequestTableViewCell.reuseIdentifier, for: indexPath) as? MyRequestTableViewCell else {return UITableViewCell()}

        cell.configure(with: item)
        cell.onViewDetailsTapped = { [weak self] in
            self?.viewModel.viewDetails(at: indexPath)
        }
        return cell
    }
}
