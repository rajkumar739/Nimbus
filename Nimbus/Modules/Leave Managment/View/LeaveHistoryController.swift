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
    
    private var historyList: [LeaveHistoryItem] = [
        LeaveHistoryItem(leaveType: "Casual Leave", durationText: "07/12 · 1 day", status: .pending),
        LeaveHistoryItem(leaveType: "Casual Leave", durationText: "07/12 · 1 day", status: .pending),
        LeaveHistoryItem(leaveType: "Casual Leave", durationText: "10 Nov · 1 day", status: .approved),
        LeaveHistoryItem(leaveType: "Short Leave", durationText: "18 Nov · 2 hrs", status: .approved),
        LeaveHistoryItem(leaveType: "Casual Leave", durationText: "2 Dec – 3 Dec · 2 days", status: .pending),
        LeaveHistoryItem(leaveType: "Casual Leave", durationText: "3 Oct · 1 day", status: .rejected)
    ]
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupSegmentControl()
        setupTableView()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        segmentLeave.selectedSegmentIndex = 2
    }
    
    // MARK: - Public Data Helpers
    
    func addHistoryItem(leaveType: String, durationText: String, status: LeaveHistoryStatus = .pending) {
        let newItem = LeaveHistoryItem(leaveType: leaveType, durationText: durationText, status: status)
        historyList.insert(newItem, at: 0)
        tableHistoryView?.reloadData()
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
    }
    
    private func setupSegmentControl() {
        segmentLeave.isHidden = false
        segmentLeave.selectedSegmentTintColor = .white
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
        tableHistoryView.estimatedRowHeight = 85
        tableHistoryView.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)
    }
    
    // MARK: - Actions
    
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
        return historyList.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "LeaveHistoryTableViewCell",for: indexPath) as? LeaveHistoryTableViewCell else {return UITableViewCell()}
        
        let item = historyList[indexPath.row]
        cell.configure(with: item)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
