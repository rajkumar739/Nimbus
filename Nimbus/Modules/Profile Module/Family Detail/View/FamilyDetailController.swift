//
//  FamilyDetailController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import UIKit

class FamilyDetailController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var tblView: UITableView!

    // MARK: - Properties

    var viewModel: FamilyDetailViewModelProtocol = FamilyDetailViewModel()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        setupNavigationBar()
        bindViewModel()
        viewModel.loadFamilyDetails()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        tblView?.superview?.backgroundColor = .clear
    }

    private func setupTableView() {
        tblView?.delegate = self
        tblView?.dataSource = self
        tblView?.backgroundColor = .clear
        tblView?.separatorStyle = .none
        tblView?.showsVerticalScrollIndicator = false
        tblView?.allowsSelection = false
        tblView?.rowHeight = UITableView.automaticDimension
        tblView?.estimatedRowHeight = 594
        tblView?.contentInset = UIEdgeInsets(
            top: CommonNavigationBar.defaultHeight,
            left: 0,
            bottom: 16,
            right: 0
        )
        tblView?.scrollIndicatorInsets = tblView?.contentInset ?? .zero
    }

    private func setupNavigationBar() {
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

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                if self.viewModel.familyMembers.isEmpty {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.tblView?.reloadData()
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
    }

    // MARK: - Navigation

    private func handleBackAction() {
        if let nav = navigationController, nav.viewControllers.first != self {
            nav.popViewController(animated: true)
        } else if presentingViewController != nil {
            dismiss(animated: true)
        }
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension FamilyDetailController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.familyMembers.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: FamilyDetailTableViewCell.reuseIdentifier,
            for: indexPath
        ) as? FamilyDetailTableViewCell else {
            return UITableViewCell()
        }

        let member = viewModel.familyMembers[indexPath.row]
        cell.configure(with: member)
        return cell
    }
}
