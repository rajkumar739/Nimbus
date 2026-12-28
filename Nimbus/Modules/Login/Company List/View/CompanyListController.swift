//
//  CompanyListController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import UIKit

class CompanyListController: UIViewController {

    // MARK: - Outlets

    @IBOutlet weak var viewTop: UIView!
    @IBOutlet weak var viewBottom: UIView!
    @IBOutlet weak var tblView: UITableView!

    // MARK: - Public Properties

    var loginResponse: LoginResponse? {
        didSet {
            guard let response = loginResponse else { return }
            viewModel.configure(with: response)
            if isViewLoaded {
                updateHeaderText()
                reloadCompanyList()
            }
        }
    }

    var companies: [LoginCompany] {
        get { viewModel.companies }
        set {
            viewModel.configure(companies: newValue, selectedCompanyID: selectedCompanyID)
            if isViewLoaded {
                reloadCompanyList()
            }
        }
    }

    var selectedCompanyID: Int? {
        get { viewModel.selectedCompanyID }
        set {
            viewModel.selectedCompanyID = newValue
            if isViewLoaded {
                reloadCompanyList()
            }
        }
    }

    var onCompanySelected: ((LoginCompany) -> Void)?

    // MARK: - Dependencies & Private UI

    private var viewModel: CompanyListViewModelProtocol = CompanyListViewModel()
    private let headerGreetingLabel = UILabel()

    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = AppConstants.Strings.companyListEmpty
        label.font = AppFonts.subheadline
        label.textColor = AppColors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupHeaderContent()
        setupTableView()
        bindViewModel()
        updateHeaderText()
        reloadCompanyList()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        viewBottom.addNimbusGradient()
    }

    // MARK: - Configuration

    func configure(
        with response: LoginResponse,
        viewModel: CompanyListViewModelProtocol? = nil,
        onSelect: ((LoginCompany) -> Void)? = nil
    ) {
        if let viewModel = viewModel {
            self.viewModel = viewModel
        }
        self.onCompanySelected = onSelect
        self.loginResponse = response
    }

    // MARK: - UI Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        viewTop.backgroundColor = AppColors.background
        viewTop.layer.cornerRadius = 24
        viewTop.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        viewTop.layer.masksToBounds = true
    }

    private func setupHeaderContent() {
        headerGreetingLabel.font = AppFonts.subheadlineMedium
        headerGreetingLabel.textColor = AppColors.textOnPrimary.withAlphaComponent(0.85)
        headerGreetingLabel.numberOfLines = 1

        let stack = UIStackView(arrangedSubviews: [headerGreetingLabel])
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false

        viewBottom.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: viewBottom.leadingAnchor, constant: AppConstants.UI.horizontalPadding),
            stack.trailingAnchor.constraint(equalTo: viewBottom.trailingAnchor, constant: -AppConstants.UI.horizontalPadding),
            stack.bottomAnchor.constraint(equalTo: viewBottom.bottomAnchor, constant: -28),
            stack.topAnchor.constraint(greaterThanOrEqualTo: viewBottom.safeAreaLayoutGuide.topAnchor, constant: 12)
        ])
    }

    private func setupTableView() {
        tblView.backgroundColor = .clear
        tblView.separatorStyle = .none
        tblView.showsVerticalScrollIndicator = false
        tblView.rowHeight = UITableView.automaticDimension
        tblView.estimatedRowHeight = 76
        tblView.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)
        tblView.delegate = self
        tblView.dataSource = self
    }

    private func bindViewModel() {
        viewModel.onCompaniesUpdated = { [weak self] _ in
            guard let self = self, self.isViewLoaded else { return }
            self.reloadCompanyList()
        }

        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            self.tblView.isUserInteractionEnabled = !isLoading
            if isLoading {
                self.showLoadingHUD(message: AppConstants.Strings.companySelectionLoading)
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onCompanySelectionSuccess = { [weak self] selectedCompany, _ in
            guard let self = self else { return }
            self.onCompanySelected?(selectedCompany)
            self.navigateToMainTabBar()
        }

        viewModel.onErrorOccurred = { [weak self] title, message, requiresReauthentication in
            guard let self = self else { return }
            self.showAlert(title: title, message: message) { [weak self] in
                if requiresReauthentication {
                    self?.navigateToLogin()
                }
            }
        }
    }

    private func updateHeaderText() {
        if let name = viewModel.welcomeName {
            headerGreetingLabel.text = "Welcome, \(name)"
            headerGreetingLabel.isHidden = false
        } else {
            headerGreetingLabel.isHidden = true
        }
    }

    private func reloadCompanyList() {
        tblView.backgroundView = viewModel.companies.isEmpty ? emptyStateLabel : nil
        tblView.reloadData()
    }

    // MARK: - Navigation

    private func navigateToMainTabBar() {
        let tabBarController = MainTabBarController()
        setRootViewController(tabBarController)
    }

    private func navigateToLogin() {
        if let navigationController = navigationController,
           navigationController.viewControllers.contains(where: { $0 is LoginController }) {
            navigationController.popToRootViewController(animated: true)
            return
        }

        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(
            withIdentifier: "LoginController"
        ) as? LoginController else {
            return
        }

        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension CompanyListController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.companies.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: CompanyListTableViewCell.reuseIdentifier,
            for: indexPath
        ) as? CompanyListTableViewCell else {
            return UITableViewCell()
        }

        let company = viewModel.companies[indexPath.row]
        let isSelected = (company.compID != nil && company.compID == viewModel.selectedCompanyID)
        cell.configure(with: company, isSelected: isSelected)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        viewModel.selectCompany(at: indexPath.row)
    }
}
