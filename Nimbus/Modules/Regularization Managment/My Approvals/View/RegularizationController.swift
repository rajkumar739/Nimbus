//
//  RegularizationController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 03/12/26.
//

import UIKit

class RegularizationController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var collectionViewTeam: UICollectionView!
    @IBOutlet weak var lblStatusPending: UILabel!
    @IBOutlet weak var collectionViewStatus: UICollectionView!
    @IBOutlet weak var tblViewApproval: UITableView!
    @IBOutlet weak var segmentApproval: UISegmentedControl!

    // MARK: - ViewModel

    private let viewModel: RegularizationViewModelProtocol = RegularizationViewModel()

    // MARK: - UI Controls

    private let refreshControl = UIRefreshControl()

    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "No regularization approvals found."
        label.font = AppFonts.subheadline
        label.textColor = AppColors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    // MARK: - Child View Controllers

    private lazy var myRequestViewController: MyRequestController? = {
        storyboard?.instantiateViewController(withIdentifier: "MyRequestController") as? MyRequestController
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        lblStatusPending?.adjustsFontSizeToFitWidth = true
        lblStatusPending?.minimumScaleFactor = 0.78
        setupSegmentedControl()
        setupCollectionViews()
        setupTableView()
        bindViewModel()
        viewModel.loadRequests()
        updateTabContent(for: segmentApproval?.selectedSegmentIndex ?? 0)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        lblStatusPending?.setCornerRadius((lblStatusPending?.bounds.height ?? 30) / 2)
    }

    // MARK: - Setup

    private func setupSegmentedControl() {
        segmentApproval?.setTitleTextAttributes(
            [.foregroundColor: AppColors.royalBlue, .font: AppFonts.buttonSmall],
            for: .selected
        )
        segmentApproval?.setTitleTextAttributes(
            [.foregroundColor: AppColors.textSecondary, .font: AppFonts.buttonSmall],
            for: .normal
        )
    }

    private func updateTabContent(for selectedIndex: Int) {
        let showMyRequests = selectedIndex == 1

        if showMyRequests {
            embedMyRequestControllerIfNeeded()
        }

        myRequestViewController?.view.isHidden = !showMyRequests
        collectionViewTeam?.isHidden = showMyRequests
        lblStatusPending?.isHidden = showMyRequests
        collectionViewStatus?.isHidden = showMyRequests
        tblViewApproval?.isHidden = showMyRequests
    }

    private func embedMyRequestControllerIfNeeded() {
        guard let myRequestVC = myRequestViewController,
              myRequestVC.parent == nil,
              let segmentControl = segmentApproval else { return }

        addChild(myRequestVC)
        myRequestVC.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(myRequestVC.view)

        NSLayoutConstraint.activate([
            myRequestVC.view.topAnchor.constraint(equalTo: segmentControl.bottomAnchor, constant: 10),
            myRequestVC.view.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            myRequestVC.view.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            myRequestVC.view.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        myRequestVC.didMove(toParent: self)
    }

    private func setupCollectionViews() {
        [collectionViewTeam, collectionViewStatus].forEach { collectionView in
            collectionView?.delegate = self
            collectionView?.dataSource = self
            collectionView?.showsHorizontalScrollIndicator = false
            (collectionView?.collectionViewLayout as? UICollectionViewFlowLayout)?.estimatedItemSize = .zero
        }
    }

    private func setupTableView() {
        tblViewApproval?.delegate = self
        tblViewApproval?.dataSource = self
        tblViewApproval?.separatorStyle = .none
        tblViewApproval?.showsVerticalScrollIndicator = false
        tblViewApproval?.rowHeight = UITableView.automaticDimension
        tblViewApproval?.estimatedRowHeight = 260

        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        tblViewApproval?.refreshControl = refreshControl

        let nib = UINib(nibName: RegularizationHistoryTableViewCell.reuseIdentifier, bundle: nil)
        tblViewApproval?.register(nib, forCellReuseIdentifier: RegularizationHistoryTableViewCell.reuseIdentifier)
    }

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                if !self.refreshControl.isRefreshing {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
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
    }

    // MARK: - UI Updates

    private func refreshUI() {
        lblStatusPending?.text = viewModel.pendingBadgeText()
        collectionViewTeam?.reloadData()
        collectionViewStatus?.reloadData()
        emptyStateLabel.text = viewModel.emptyStateMessage()
        tblViewApproval?.backgroundView = viewModel.isRequestsEmpty ? emptyStateLabel : nil
        tblViewApproval?.reloadData()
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

    private func presentRemarkPopup(for indexPath: IndexPath, action: RegularizationApprovalAction) {
        guard let item = viewModel.request(at: indexPath) else { return }
        let popup = RegularizationRemarkPopupController(
            action: action,
            requesterTitle: item.headerDisplayText
        ) { [weak self] remarks in
            self?.viewModel.processRequest(at: indexPath, action: action, remarks: remarks)
        }
        present(popup, animated: true)
    }

    // MARK: - Actions

    @objc private func handlePullToRefresh() {
        viewModel.loadRequests()
    }

    @IBAction func segmentAprove(_ sender: Any) {
        let selectedIndex = segmentApproval?.selectedSegmentIndex ?? 0
        viewModel.selectTab(selectedIndex == 0 ? .approvals : .myRequests)
        updateTabContent(for: selectedIndex)
    }

}

// MARK: - UICollectionViewDataSource & UICollectionViewDelegateFlowLayout

extension RegularizationController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if collectionView == collectionViewTeam {
            return viewModel.numberOfRoles()
        } else {
            return viewModel.numberOfStatuses()
        }
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: RegularizationFilterCollectionViewCell.reuseIdentifier,for: indexPath) as? RegularizationFilterCollectionViewCell else {return UICollectionViewCell()}

        if collectionView == collectionViewTeam {
            cell.configure(title: viewModel.roleTitle(at: indexPath.item),
                isSelected: viewModel.isRoleSelected(at: indexPath.item))
        } else {
            cell.configure(title: viewModel.statusTitle(at: indexPath.item),
                isSelected: viewModel.isStatusSelected(at: indexPath.item))
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView == collectionViewTeam {
            viewModel.selectRole(at: indexPath.item)
        } else {
            viewModel.selectStatus(at: indexPath.item)
        }
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let title = collectionView == collectionViewTeam
            ? viewModel.roleTitle(at: indexPath.item)
            : viewModel.statusTitle(at: indexPath.item)

        let textWidth = (title as NSString).size(withAttributes: [.font: AppFonts.buttonSmall]).width
        let pillWidth = max(ceil(textWidth) + 36, 72)
        let itemHeight = collectionView.bounds.height > 0 ? collectionView.bounds.height : 65
        return CGSize(width: pillWidth, height: itemHeight)
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return 10
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        return 10
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, insetForSectionAt section: Int) -> UIEdgeInsets {
        return UIEdgeInsets(top: 0, left: 4, bottom: 0, right: 4)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension RegularizationController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.numberOfRequests()
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let item = viewModel.request(at: indexPath),
       let cell = tableView.dequeueReusableCell(withIdentifier: RegularizationHistoryTableViewCell.reuseIdentifier,
         for: indexPath) as? RegularizationHistoryTableViewCell else {return UITableViewCell()}

        cell.configure(with: item, showActionButtons: viewModel.shouldShowActionButtons(for: item))
        cell.onApproveTapped = { [weak self, weak cell] in
            guard let self = self,let cell = cell,let currentIndexPath = self.tblViewApproval?.indexPath(for: cell) else { return }
            self.presentRemarkPopup(for: currentIndexPath, action: .approve)
        }
        cell.onRejectTapped = { [weak self, weak cell] in
            guard let self = self,let cell = cell,let currentIndexPath = self.tblViewApproval?.indexPath(for: cell) else { return }
            self.presentRemarkPopup(for: currentIndexPath, action: .reject)
        }
        cell.onViewDetailsTapped = { [weak self, weak cell] in
            guard let self = self,let cell = cell,let currentIndexPath = self.tblViewApproval?.indexPath(for: cell) else { return }
            self.viewModel.viewDetails(at: currentIndexPath)
        }
        return cell
    }
}
