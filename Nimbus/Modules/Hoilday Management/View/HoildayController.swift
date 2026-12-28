//
//  HoildayController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

// MARK: - HoildayController

class HoildayController: UIViewController {

    // MARK: - Outlets
    
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblStateTitle: UILabel!
    @IBOutlet weak var segmetnState: UISegmentedControl!
    @IBOutlet weak var txtFieldState: UITextField!
    @IBOutlet weak var tblViewHoilday: UITableView!
    @IBOutlet weak var viewForHoilday: UIView!
    @IBOutlet weak var tblStateView: UITableView!
    @IBOutlet weak var btnYear: UIButton!
    
    // MARK: - Dependencies
    
    private var viewModel: HolidayViewModelProtocol = HolidayViewModel()
    private let availableYears: [String] = ["2025", "2026", "2027"]
    private lazy var selectedYear: String = {
        let initial = viewModel.currentYearText
        return availableYears.contains(initial) ? initial : "2026"
    }()
    
    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "No holidays found for the selected filter."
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
        setupStateTextField()
        setupStateDropdown()
        setupSegmentControl()
        setupTableView()
        setupTapToDismiss()
        bindViewModel()
        viewModel.loadHolidays()
        viewModel.fetchHolidayStates()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        btnYear.layer.cornerRadius = btnYear.bounds.height / 2
    }
    
    // MARK: - Configuration
    
    func configure(viewModel: HolidayViewModelProtocol) {
        self.viewModel = viewModel
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        
        lblTitle?.text = viewModel.screenTitle
        lblTitle?.font = AppFonts.title2
        lblTitle?.textColor = AppColors.textPrimary
        
        
        btnYear.setCornerRadius(13)
        
        lblStateTitle?.text = "State"
        lblStateTitle?.font = AppFonts.captionSemiBold
        lblStateTitle?.textColor = AppColors.textSecondary
    }
    
    private func setupStateTextField() {
        txtFieldState.applyNimbusInputStyle(placeholder: "Select a State", leftPadding: 14)
        txtFieldState.tintColor = .clear
        txtFieldState.delegate = self
        txtFieldState.addTarget(self, action: #selector(stateTextChanged), for: .editingChanged)
    }
    
    private func setupStateDropdown() {
        viewForHoilday.isHidden = true
        viewForHoilday.layer.cornerRadius = 12
        viewForHoilday.layer.borderWidth = 1
        viewForHoilday.layer.borderColor = AppColors.border.cgColor
        viewForHoilday.layer.shadowColor = UIColor.black.cgColor
        viewForHoilday.layer.shadowOpacity = 0.08
        viewForHoilday.layer.shadowOffset = CGSize(width: 0, height: 4)
        viewForHoilday.layer.shadowRadius = 8
        viewForHoilday.clipsToBounds = false
        
        tblStateView.delegate = self
        tblStateView.dataSource = self
        tblStateView.layer.cornerRadius = 12
        tblStateView.clipsToBounds = true
        tblStateView.backgroundColor = .clear
        tblStateView.separatorColor = AppColors.border
        tblStateView.separatorInset = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        tblStateView.rowHeight = 40
        tblStateView.tableFooterView = UIView()
        
        view.bringSubviewToFront(viewForHoilday)
    }
    
    private func bindViewModel() {
        viewModel.onStatesLoadingChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading && !self.viewForHoilday.isHidden {
                self.showLoadingHUD(message: "Loading states...")
            } else if !self.viewModel.isLoadingHolidays {
                self.hideLoadingHUD()
            }
        }

        viewModel.onHolidaysLoadingChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                self.showLoadingHUD(message: "Loading holidays...")
            } else if !self.viewModel.isLoadingStates || self.viewForHoilday.isHidden {
                self.hideLoadingHUD()
            }
        }
        
        viewModel.onStatesUpdated = { [weak self] in
            self?.tblStateView.reloadData()
        }
        
        viewModel.onHolidaysUpdated = { [weak self] in
            guard let self = self else { return }
            self.tblViewHoilday.backgroundView = self.viewModel.isHolidayListEmpty ? self.emptyStateLabel : nil
            self.tblViewHoilday.reloadData()
        }
        
        viewModel.onErrorOccurred = { [weak self] title, message in
            guard let self = self else { return }
            // Suppress background state-prefetch errors unless the dropdown is open.
            if title == HolidayViewModel.Constants.fetchStatesErrorTitle && self.viewForHoilday.isHidden {
                return
            }
            self.showAlert(title: title, message: message)
        }
    }
    
    private func toggleStateDropdown() {
        if viewForHoilday.isHidden {
            showStateDropdown()
        } else {
            hideStateDropdown()
        }
    }
    
    private func showStateDropdown() {
        view.endEditing(true)
        view.bringSubviewToFront(viewForHoilday)
        tblStateView.reloadData()
        viewForHoilday.isHidden = false
        if viewModel.states.isEmpty && !viewModel.isLoadingStates {
            viewModel.fetchHolidayStates()
        } else if viewModel.isLoadingStates {
            showLoadingHUD(message: "Loading states...")
        }
    }
    
    private func hideStateDropdown() {
        guard viewForHoilday != nil, !viewForHoilday.isHidden else { return }
        viewForHoilday.isHidden = true
        if !viewModel.isLoadingHolidays {
            hideLoadingHUD()
        }
    }
    
    private func setupTapToDismiss() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc internal override func dismissKeyboard() {
        view.endEditing(true)
        hideStateDropdown()
    }
    
    private func setupSegmentControl() {
        segmetnState.setTitle("All holidays", forSegmentAt: 0)
        segmetnState.setTitle("State holidays", forSegmentAt: 1)
        segmetnState.applyNimbusSegmentStyle()
    }
    
    private func setupTableView() {
        let nib = UINib(nibName: HoildayTableViewCell.reuseIdentifier, bundle: nil)
        tblViewHoilday.register(nib, forCellReuseIdentifier: HoildayTableViewCell.reuseIdentifier)
        
        tblViewHoilday.delegate = self
        tblViewHoilday.dataSource = self
        tblViewHoilday.separatorStyle = .none
        tblViewHoilday.backgroundColor = .clear
        tblViewHoilday.showsVerticalScrollIndicator = false
        tblViewHoilday.rowHeight = UITableView.automaticDimension
        tblViewHoilday.estimatedRowHeight = 84
        tblViewHoilday.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)
        
        if #available(iOS 15.0, *) {
            tblViewHoilday.sectionHeaderTopPadding = 8
        }
    }
    
    // MARK: - Actions
    
    @objc private func stateTextChanged() {
        viewModel.updateStateQuery(txtFieldState.text ?? "")
    }
    
    @IBAction func segmentStateAction(_ sender: Any) {
        viewModel.updateSegmentIndex(segmetnState.selectedSegmentIndex)
    }
    
    @IBAction func btnYearAction(_ sender: Any) {
        setupYearMenu()

        // Year selection is handled via `btnYear.menu` (`showsMenuAsPrimaryAction = true`).
    }
    
    // MARK: - Year Menu
    
    private func setupYearMenu() {
        btnYear.setTitle(selectedYear, for: .normal)
        btnYear.showsMenuAsPrimaryAction = true
        updateYearMenu()
    }
    
    private func updateYearMenu() {
        let actions = availableYears.map { year in
            UIAction(title: year,state: year == selectedYear ? .on : .off) { [weak self] _ in
                self?.selectYear(year)
            }
        }
        btnYear.menu = UIMenu(title: "Select Year", options: .singleSelection, children: actions)
    }
    
    private func selectYear(_ year: String) {
        selectedYear = year
        btnYear.setTitle(year, for: .normal)
        updateYearMenu()
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension HoildayController: UITableViewDataSource, UITableViewDelegate {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        if tableView == tblStateView {
            return 1
        }
        return viewModel.numberOfHolidaySections()
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == tblStateView {
            return viewModel.numberOfStateOptions()
        }
        return viewModel.numberOfHolidayRows(in: section)
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView == tblStateView {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "StateTableViewCell", for: indexPath) as? StateTableViewCell else {
                return UITableViewCell()
            }
            cell.lblStateNam?.text = viewModel.stateOptionTitle(at: indexPath.row)
            cell.lblStateNam?.font = AppFonts.custom(.medium, size: 14)
            cell.lblStateNam?.textColor = AppColors.textPrimary
            cell.backgroundColor = .clear
            return cell
        }
        
        guard let holiday = viewModel.holidayItem(atSection: indexPath.section, row: indexPath.row),
              let cell = tableView.dequeueReusableCell(withIdentifier: HoildayTableViewCell.reuseIdentifier, for: indexPath) as? HoildayTableViewCell else {
            return UITableViewCell()
        }
        
        cell.configure(with: holiday)
        return cell
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        if tableView == tblStateView {
            return nil
        }
        let headerView = UIView()
        headerView.backgroundColor = AppColors.background
        
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = viewModel.holidaySectionTitle(at: section)
        titleLabel.font = AppFonts.sectionHeader
        titleLabel.textColor = AppColors.textPrimary
        
        headerView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            titleLabel.topAnchor.constraint(equalTo: headerView.topAnchor, constant: 6),
            titleLabel.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -6)
        ])
        
        return headerView
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        if tableView == tblStateView {
            return 0
        }
        return 36
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if tableView == tblStateView {
            hideStateDropdown()
            viewModel.selectStateOption(at: indexPath.row)
            txtFieldState.text = viewModel.selectedStateDisplayText
            return
        }
        hideStateDropdown()
        view.endEditing(true)
    }
}

// MARK: - UITextFieldDelegate

extension HoildayController: UITextFieldDelegate {
    
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        if textField == txtFieldState {
            toggleStateDropdown()
            return false
        }
        return true
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

// MARK: - UIGestureRecognizerDelegate

extension HoildayController: UIGestureRecognizerDelegate {
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if let touchedView = touch.view,
           touchedView.isDescendant(of: viewForHoilday) || touchedView.isDescendant(of: txtFieldState) {
            return false
        }
        return true
    }
}
