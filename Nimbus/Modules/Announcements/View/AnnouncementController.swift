//
//  AnnouncementController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

class AnnouncementController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var tblAnnouncementView: UITableView!
    @IBOutlet weak var viewNavigation: CommonNavigationBar!

    // MARK: - ViewModel

    private let viewModel: AnnouncementViewModelProtocol = AnnouncementViewModel()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        setupTableView()
        bindViewModel()
        viewModel.loadAnnouncements()
    }

    // MARK: - UI Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
    }

    private func setupNavigationBar() {
        if let viewNavigation = viewNavigation {
            viewNavigation.configure(
                title: viewModel.screenTitle,
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                }
            )
        } else {
            CommonNavigationBar.attach(
                to: self,
                title: viewModel.screenTitle,
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                }
            )
        }
    }

    private func setupTableView() {
        tblAnnouncementView?.delegate = self
        tblAnnouncementView?.dataSource = self
        tblAnnouncementView?.rowHeight = UITableView.automaticDimension
        tblAnnouncementView?.estimatedRowHeight = 140
        tblAnnouncementView?.showsVerticalScrollIndicator = false
        tblAnnouncementView?.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)
    }

    private func bindViewModel() {
        viewModel.onDataUpdated = { [weak self] in
            self?.tblAnnouncementView?.reloadData()
        }
    }

    // MARK: - Actions

    private func handleBackAction() {
        if let nav = navigationController, nav.viewControllers.first != self {
            nav.popViewController(animated: true)
        } else if presentingViewController != nil {
            dismiss(animated: true)
        }
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension AnnouncementController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.numberOfRows()
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let item = viewModel.announcement(at: indexPath),
              let cell = tableView.dequeueReusableCell(
                  withIdentifier: AnnouncementHistoryViewCell.reuseIdentifier,
                  for: indexPath
              ) as? AnnouncementHistoryViewCell else {
            return UITableViewCell()
        }

        cell.configure(with: item)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        viewModel.markAsRead(at: indexPath)
    }
}
