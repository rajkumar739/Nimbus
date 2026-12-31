//
//  LeaveHistoryController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 30/11/26.
//

import UIKit

class LeaveHistoryController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var segmentLeave: UISegmentedControl!
    @IBOutlet weak var tableHistoryView: UITableView!

    // MARK: - Properties

    private var viewModel: LeaveHistoryViewModelProtocol = LeaveHistoryViewModel()
    private let refreshControl = UIRefreshControl()

    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "No leave history found."
        label.font = AppFonts.subheadline
        label.textColor = AppColors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private var isVisibleForUser: Bool {
        guard isViewLoaded, view.window != nil else { return false }
        if let balanceParent = parent as? LeaveBalanceController {
            return balanceParent.segmentLeave?.selectedSegmentIndex == 2
        }
        return true
    }

    // MARK: - Configuration

    func configure(viewModel: LeaveHistoryViewModelProtocol) {
        self.viewModel = viewModel
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupSegmentControl()
        setupTableView()
        bindViewModel()
        if parent == nil {
            viewModel.loadLeaveHistory()
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        segmentLeave.selectedSegmentIndex = 2
        if parent == nil {
            refreshHistory(force: true)
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if viewModel.isLoading
            && !refreshControl.isRefreshing
            && !viewModel.hasLoadedData
            && viewModel.numberOfItems() == 0
            && isVisibleForUser {
            showLoadingHUD(message: viewModel.loadingMessage)
        }
    }

    // MARK: - Public Data Helpers

    func refreshHistory(force: Bool = false) {
        if force || !viewModel.hasLoadedData {
            viewModel.loadLeaveHistory()
        } else {
            refreshTableState()
        }
    }

    func updateDefaultApprover(name: String?, imageURL: String?) {
        viewModel.updateDefaultApprover(name: name, imageURL: imageURL)
    }

    func addHistoryItem(
        leaveType: String,
        durationText: String,
        appliedDateText: String? = nil,
        reason: String? = nil,
        status: LeaveHistoryStatus = .pending,
        attachment: LeaveHistoryAttachment? = nil
    ) {
        viewModel.addHistoryItem(
            leaveType: leaveType,
            durationText: durationText,
            appliedDateText: appliedDateText,
            reason: reason,
            status: status,
            attachment: attachment
        )
    }

    // MARK: - ViewModel Binding

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                if !self.refreshControl.isRefreshing
                    && self.isVisibleForUser
                    && !self.viewModel.hasLoadedData
                    && self.viewModel.numberOfItems() == 0 {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
                if self.refreshControl.isRefreshing {
                    self.refreshControl.endRefreshing()
                }
                self.refreshTableState()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.refreshTableState()
        }

        viewModel.onErrorOccurred = { [weak self] title, message, requiresReauthentication in
            guard let self = self else { return }
            self.refreshTableState()
            guard self.isVisibleForUser else { return }
            self.showAlert(title: title, message: message) { [weak self] in
                if requiresReauthentication {
                    self?.navigateToLogin()
                }
            }
        }
    }

    // MARK: - UI Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
    }

    private func setupSegmentControl() {
        segmentLeave.isHidden = false
        segmentLeave.selectedSegmentTintColor = AppColors.background
        segmentLeave.backgroundColor = AppColors.surfaceSecondary
        segmentLeave.layer.cornerRadius = 16
        segmentLeave.clipsToBounds = true

        let normalAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: AppColors.textSecondary,
            .font: AppFonts.custom(.medium, size: 14)
        ]
        let selectedAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: AppColors.royalBlue,
            .font: AppFonts.custom(.bold, size: 14)
        ]

        segmentLeave.setTitleTextAttributes(normalAttributes, for: .normal)
        segmentLeave.setTitleTextAttributes(selectedAttributes, for: .selected)
        segmentLeave.selectedSegmentIndex = 2
    }

    private func setupTableView() {
        tableHistoryView.delegate = self
        tableHistoryView.dataSource = self
        tableHistoryView.separatorStyle = .none
        tableHistoryView.backgroundColor = .clear
        tableHistoryView.showsVerticalScrollIndicator = false
        tableHistoryView.rowHeight = UITableView.automaticDimension
        tableHistoryView.estimatedRowHeight = 300
        tableHistoryView.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)

        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        tableHistoryView.refreshControl = refreshControl

        let nib = UINib(nibName: HistroyLeaveTableViewCell.reuseIdentifier, bundle: nil)
        tableHistoryView.register(
            nib,
            forCellReuseIdentifier: HistroyLeaveTableViewCell.reuseIdentifier
        )
        tableHistoryView.backgroundView = viewModel.isHistoryEmpty ? emptyStateLabel : nil
    }

    private func refreshTableState() {
        tableHistoryView?.backgroundView = viewModel.isHistoryEmpty ? emptyStateLabel : nil
        tableHistoryView?.reloadData()
    }

    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else { return }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }

    // MARK: - Navigation & Row Actions

    private func presentDetails(for item: LeaveHistoryItem) {
        let detailVC = LeaveHistoryDetailController(item: item)
        pushOrPresent(detailVC)
    }

    private func presentAttachment(for item: LeaveHistoryItem) {
        guard let attachment = item.attachment else {
            showAlert(
                title: "Attachment",
                message: "No attachment file preview is available for this leave request."
            )
            return
        }

        let documentVC: DocumentViewController
        switch attachment {
        case .remoteURL(let rawURLString, _):
            let resolvedURLString = LeaveApproverVisualHelper.resolvedURLString(from: rawURLString) ?? rawURLString
            documentVC = DocumentViewController(
                documentURLString: resolvedURLString,
                documentTitle: attachment.displayFileName
            )

        case .localFile(let file):
            documentVC = DocumentViewController(
                fileData: file.data,
                fileName: file.fileName,
                mimeType: file.mimeType,
                documentTitle: file.fileName
            )
        }

        documentVC.hidesBottomBarWhenPushed = true
        pushOrPresent(documentVC)
    }

    private func pushOrPresent(_ viewController: UIViewController) {
        if let nav = navigationController {
            nav.pushViewController(viewController, animated: true)
        } else {
            viewController.modalPresentationStyle = .fullScreen
            let presenter = topMostViewController()
            presenter.present(viewController, animated: true)
        }
    }

    private func confirmCancelLeave(at indexPath: IndexPath) {
        guard let item = viewModel.item(at: indexPath),
              item.canCancel else {
            return
        }

        let alert = UIAlertController(
            title: "Cancel Leave Request",
            message: "Are you sure you want to cancel your \(item.leaveTypeDisplayText) (\(item.durationText))?",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Keep", style: .cancel))
        alert.addAction(UIAlertAction(title: "Cancel Leave", style: .destructive) { [weak self] _ in
            guard let self = self else { return }
            self.viewModel.markCancelled(at: indexPath)
        })
        present(alert, animated: true)
    }

    // MARK: - Actions

    @objc private func handlePullToRefresh() {
        viewModel.loadLeaveHistory()
    }

    @IBAction func segmentLeaveAction(_ sender: Any) {
        let selectedIndex = (sender as? UISegmentedControl)?.selectedSegmentIndex ?? segmentLeave.selectedSegmentIndex

        if let balanceParent = parent as? LeaveBalanceController {
            balanceParent.switchToTab(index: selectedIndex)
            return
        }

        switch selectedIndex {
        case 0:
            // Switch to Balance
            if let nav = navigationController {
                if let balanceVC = nav.viewControllers.first(where: { $0 is LeaveBalanceController }) {
                    nav.popToViewController(balanceVC, animated: true)
                } else if let balanceVC = storyboard?.instantiateViewController(withIdentifier: "LeaveBalanceController") as? LeaveBalanceController {
                    nav.pushViewController(balanceVC, animated: true)
                }
            }
        case 1:
            // Switch to Apply
            if let nav = navigationController {
                if let applyVC = nav.viewControllers.first(where: { $0 is LeaveApplyController }) {
                    nav.popToViewController(applyVC, animated: true)
                } else if let applyVC = storyboard?.instantiateViewController(withIdentifier: "LeaveApplyController") as? LeaveApplyController {
                    nav.pushViewController(applyVC, animated: true)
                }
            }
        case 2:
            // Already on History
            break
        default:
            break
        }
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension LeaveHistoryController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.numberOfItems()
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let item = viewModel.item(at: indexPath),
              let cell = tableView.dequeueReusableCell(
                withIdentifier: HistroyLeaveTableViewCell.reuseIdentifier,
                for: indexPath
              ) as? HistroyLeaveTableViewCell else {
            return UITableViewCell()
        }

        cell.configure(with: item)

        cell.onViewDetailsTapped = { [weak self, weak cell] in
            guard let self = self,
                  let cell = cell,
                  let currentIndexPath = self.tableHistoryView.indexPath(for: cell),
                  let currentItem = self.viewModel.item(at: currentIndexPath) else { return }
            self.presentDetails(for: currentItem)
        }

        cell.onAttachmentTapped = { [weak self, weak cell] in
            guard let self = self,
                  let cell = cell,
                  let currentIndexPath = self.tableHistoryView.indexPath(for: cell),
                  let currentItem = self.viewModel.item(at: currentIndexPath) else { return }
            self.presentAttachment(for: currentItem)
        }

        cell.onCancelTapped = { [weak self, weak cell] in
            guard let self = self,
                  let cell = cell,
                  let currentIndexPath = self.tableHistoryView.indexPath(for: cell) else { return }
            self.confirmCancelLeave(at: currentIndexPath)
        }

        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
