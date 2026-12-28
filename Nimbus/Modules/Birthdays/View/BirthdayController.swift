//
//  BirthdayController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

class BirthdayController: UIViewController {

    // MARK: - Outlets
    
    @IBOutlet weak var tblBirthdayView: UITableView!
    @IBOutlet weak var viewNavgation: CommonNavigationBar!
    @IBOutlet weak var tblViewList: UITableView!
    @IBOutlet weak var txtFieldEvent: UITextField! 
    
    // MARK: - ViewModel
    
    private var viewModel: BirthdayViewModelProtocol = BirthdayViewModel()
    private var eventChevronLabel: UILabel?
    private var eventListHeightConstraint: NSLayoutConstraint?
    
    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "No birthdays found."
        label.font = AppFonts.subheadline
        label.textColor = AppColors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        setupEventTextField()
        setupTableView()
        setupEventDropdown()
        setupTapToDismiss()
        bindViewModel()
        viewModel.loadBirthdays()
    }
    
    // MARK: - Configuration
    
    func configure(viewModel: BirthdayViewModelProtocol) {
        self.viewModel = viewModel
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
    }
    
    private func setupNavigationBar() {
        if let viewNavgation = viewNavgation {
            viewNavgation.configure(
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
    
    private func setupEventTextField() {
        guard let txtFieldEvent = txtFieldEvent else { return }
        txtFieldEvent.borderStyle = .none
        txtFieldEvent.applyNimbusInputStyle(placeholder: "Select Event", leftPadding: 14)
        txtFieldEvent.tintColor = .clear
        txtFieldEvent.text = viewModel.selectedEventType.rawValue
        txtFieldEvent.delegate = self

        let container = UIView(frame: CGRect(x: 0, y: 0, width: 34, height: 24))
        container.isUserInteractionEnabled = false

        let chevronLabel = UILabel(frame: CGRect(x: 0, y: 0, width: 22, height: 20))
        chevronLabel.text = "⌄"
        chevronLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        chevronLabel.textColor = AppColors.textSecondary
        chevronLabel.textAlignment = .center

        container.addSubview(chevronLabel)
        eventChevronLabel = chevronLabel
        txtFieldEvent.rightView = container
        txtFieldEvent.rightViewMode = .always
    }

    private func setupTableView() {
        tblViewList?.delegate = self
        tblViewList?.dataSource = self
        tblViewList?.rowHeight = 40
        tblViewList?.estimatedRowHeight = 40
        tblViewList?.showsVerticalScrollIndicator = false
        tblViewList?.separatorColor = AppColors.border
        tblViewList?.separatorInset = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        tblViewList?.tableFooterView = UIView()
        if #available(iOS 15.0, *) {
            tblViewList?.sectionHeaderTopPadding = 0
        }

        tblBirthdayView?.delegate = self
        tblBirthdayView?.dataSource = self
        tblBirthdayView?.rowHeight = UITableView.automaticDimension
        tblBirthdayView?.estimatedRowHeight = 96
        tblBirthdayView?.showsVerticalScrollIndicator = false
        tblBirthdayView?.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)
        
        if #available(iOS 15.0, *) {
            tblBirthdayView?.sectionHeaderTopPadding = 8
        }
    }

    private func setupEventDropdown() {
        guard let tblViewList = tblViewList else { return }
        tblViewList.isHidden = true
        tblViewList.backgroundColor = AppColors.cardSurface
        tblViewList.layer.cornerRadius = 12
        tblViewList.layer.borderWidth = 1
        tblViewList.layer.borderColor = AppColors.border.cgColor
        tblViewList.clipsToBounds = true

        if let txtFieldEvent = txtFieldEvent {
            let conflictingConstraints = view.constraints.filter { constraint in
                let involvesList = (constraint.firstItem as? AnyObject) === tblViewList ||
                    (constraint.secondItem as? AnyObject) === tblViewList
                let isVerticalEdge = constraint.firstAttribute == .top ||
                    constraint.firstAttribute == .bottom ||
                    constraint.secondAttribute == .top ||
                    constraint.secondAttribute == .bottom
                return involvesList && isVerticalEdge
            }
            NSLayoutConstraint.deactivate(conflictingConstraints)

            tblViewList.topAnchor.constraint(equalTo: txtFieldEvent.bottomAnchor, constant: 4).isActive = true
            let heightConstraint = tblViewList.heightAnchor.constraint(equalToConstant: dropdownHeight())
            heightConstraint.isActive = true
            eventListHeightConstraint = heightConstraint
        }

        view.bringSubviewToFront(tblViewList)
    }

    private func setupTapToDismiss() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleOutsideTap))
        tapGesture.cancelsTouchesInView = false
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
    }

    private func dropdownHeight() -> CGFloat {
        let maxHeight: CGFloat = 240
        let contentHeight = CGFloat(viewModel.eventTypes.count) * 40
        tblViewList?.isScrollEnabled = contentHeight > maxHeight
        return min(contentHeight, maxHeight)
    }

    private func toggleEventDropdown() {
        guard let tblViewList = tblViewList else { return }
        if tblViewList.isHidden {
            showEventDropdown()
        } else {
            hideEventDropdown()
        }
    }

    private func showEventDropdown() {
        guard let tblViewList = tblViewList else { return }
        view.endEditing(true)
        eventListHeightConstraint?.constant = dropdownHeight()
        view.bringSubviewToFront(tblViewList)
        tblViewList.reloadData()
        tblViewList.isHidden = false
        UIView.animate(withDuration: 0.2) {
            self.eventChevronLabel?.transform = CGAffineTransform(rotationAngle: .pi)
        }
    }

    private func hideEventDropdown() {
        guard let tblViewList = tblViewList, !tblViewList.isHidden else { return }
        tblViewList.isHidden = true
        UIView.animate(withDuration: 0.2) {
            self.eventChevronLabel?.transform = .identity
        }
    }
    
    private func bindViewModel() {
        viewModel.onLoadingChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                self.showLoadingHUD(message: self.viewModel.loadingMessage)
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            guard let self = self else { return }
            self.txtFieldEvent?.text = self.viewModel.selectedEventType.rawValue
            self.emptyStateLabel.text = self.viewModel.emptyStateMessage
            self.tblBirthdayView?.backgroundView = self.viewModel.isListEmpty ? self.emptyStateLabel : nil
            self.tblBirthdayView?.reloadData()
        }
        
        viewModel.onWishSent = { [weak self] person in
            guard let self = self else { return }
            let message = self.viewModel.selectedEventType == .birthday
                ? "Your birthday wish has been sent to \(person.name)."
                : "Your wish has been sent to \(person.name)."
            self.showAlert(
                title: "Wish Sent",
                message: message
            )
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
    }
    
    // MARK: - Actions

    @objc private func handleOutsideTap() {
        hideEventDropdown()
    }
    
    private func handleBackAction() {
        if let nav = navigationController, nav.viewControllers.first != self {
            nav.popViewController(animated: true)
        } else if presentingViewController != nil {
            dismiss(animated: true)
        }
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension BirthdayController: UITableViewDataSource, UITableViewDelegate {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        if tableView == tblViewList {
            return 1
        }
        return viewModel.numberOfSections()
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == tblViewList {
            return viewModel.eventTypes.count
        }
        return viewModel.numberOfRows(in: section)
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView == tblViewList {
            guard indexPath.row < viewModel.eventTypes.count,
                  let cell = tableView.dequeueReusableCell(
                    withIdentifier: BirthdayListViewCell.reuseIdentifier,
                    for: indexPath
                  ) as? BirthdayListViewCell else {
                return UITableViewCell()
            }
            let eventType = viewModel.eventTypes[indexPath.row]
            cell.configure(title: eventType.rawValue, isSelected: eventType == viewModel.selectedEventType)
            return cell
        }

        guard let person = viewModel.person(at: indexPath),
              let cell = tableView.dequeueReusableCell(withIdentifier: BirthdayTableViewCell.reuseIdentifier,for: indexPath) as? BirthdayTableViewCell else {return UITableViewCell()}
        
        cell.configure(with: person) { [weak self] in
            self?.viewModel.sendWish(at: indexPath)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        if tableView == tblViewList {
            return nil
        }

        let headerView = UIView()
        headerView.backgroundColor = AppColors.background
        
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = viewModel.sectionTitle(at: section)
        titleLabel.font = AppFonts.sectionHeader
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
        if tableView == tblViewList {
            return 0
        }
        return 36
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if tableView == tblViewList, indexPath.row < viewModel.eventTypes.count {
            let selectedType = viewModel.eventTypes[indexPath.row]
            txtFieldEvent?.text = selectedType.rawValue
            hideEventDropdown()
            viewModel.selectEventType(selectedType)
            tblViewList?.reloadData()
            return
        }
        hideEventDropdown()
    }
}

// MARK: - UITextFieldDelegate

extension BirthdayController: UITextFieldDelegate {

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        if textField == txtFieldEvent {
            toggleEventDropdown()
            return false
        }
        return true
    }
}

// MARK: - UIGestureRecognizerDelegate

extension BirthdayController: UIGestureRecognizerDelegate {

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let tblViewList = tblViewList, !tblViewList.isHidden else {
            return false
        }
        if let touchedView = touch.view {
            if touchedView.isDescendant(of: tblViewList) {
                return false
            }
            if let txtFieldEvent = txtFieldEvent, touchedView.isDescendant(of: txtFieldEvent) {
                return false
            }
        }
        return true
    }
}
