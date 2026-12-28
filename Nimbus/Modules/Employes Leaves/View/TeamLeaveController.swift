//
//  TeamLeaveController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

class TeamLeaveController: UIViewController {

    // MARK: - Outlets
    
    @IBOutlet weak var navBarView: CommonNavigationBar!
    @IBOutlet weak var lblSubtitle: UILabel!
    @IBOutlet weak var tblViewTeamLeave: UITableView!
    
    // MARK: - ViewModel
    
    private let viewModel: TeamLeaveViewModelProtocol = TeamLeaveViewModel()
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        setupTableView()
        bindViewModel()
        viewModel.loadTeamLeaves()
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        lblSubtitle?.text = viewModel.weekSubtitle
    }
    
    private func setupNavigationBar() {
        if let navBarView = navBarView {
            navBarView.configure(
                title: viewModel.screenTitle,
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                })
        } else {
            CommonNavigationBar.attach(
                to: self,
                title: viewModel.screenTitle,
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                })
        }
    }
    
    private func setupTableView() {
        tblViewTeamLeave?.delegate = self
        tblViewTeamLeave?.dataSource = self
        tblViewTeamLeave?.rowHeight = UITableView.automaticDimension
        tblViewTeamLeave?.estimatedRowHeight = 96
        tblViewTeamLeave?.showsVerticalScrollIndicator = false
        tblViewTeamLeave?.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)
        
        if #available(iOS 15.0, *) {
            tblViewTeamLeave?.sectionHeaderTopPadding = 8
        }
    }
    
    private func bindViewModel() {
        viewModel.onDataUpdated = { [weak self] in
            self?.tblViewTeamLeave?.reloadData()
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

extension TeamLeaveController: UITableViewDataSource, UITableViewDelegate {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return viewModel.numberOfSections()
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.numberOfRows(in: section)
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if viewModel.isEmptyDay(section: indexPath.section) {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: TeamEmptyDayTableViewCell.reuseIdentifier,
                for: indexPath) as? TeamEmptyDayTableViewCell else {return UITableViewCell()}
            cell.configure(message: viewModel.emptyMessage(for: indexPath.section))
            return cell
        }
        guard let entry = viewModel.entry(at: indexPath),
        let cell = tableView.dequeueReusableCell(withIdentifier: TeamMemberTableViewCell.reuseIdentifier,for: indexPath) as? TeamMemberTableViewCell else {return UITableViewCell()}
        
        cell.configure(with: entry)
        return cell
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let headerView = UIView()
        headerView.backgroundColor = AppColors.background
        
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = viewModel.sectionTitle(at: section)
        titleLabel.font = AppFonts.sectionHeader.withSize(15)
        titleLabel.textColor = AppColors.textPrimary
        
        headerView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -16),
            titleLabel.topAnchor.constraint(equalTo: headerView.topAnchor, constant: 8),
            titleLabel.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -4)
        ])
    return headerView
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 36
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
