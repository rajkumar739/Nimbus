//
//  ViewController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 25/11/26.
//

import UIKit

class ViewController: UIViewController {
    
    // Outlets
    @IBOutlet weak var headerCardView: UIView!
    @IBOutlet weak var imagePic: UIImageView!
    @IBOutlet weak var lblEmpName: UILabel!
    @IBOutlet weak var lblEmpDesignation: UILabel!
    @IBOutlet weak var checkInView: UIView!
    @IBOutlet weak var lblStatus: UILabel!
    @IBOutlet weak var lblTodayDate: UILabel!
    @IBOutlet weak var hoursView: UIView!
    @IBOutlet weak var lblhourView: UILabel!
    @IBOutlet weak var lblCheckOut: UILabel!
    @IBOutlet weak var checkOutView: UIView!
    @IBOutlet weak var lblCheckInTime: UILabel!
    @IBOutlet weak var informationEmpView: UIView!
    @IBOutlet weak var btnCheckOut: UIButton!
    @IBOutlet weak var lblRejected: UILabel!
    @IBOutlet weak var lblPending: UILabel!
    @IBOutlet weak var lblApproved: UILabel!
    @IBOutlet weak var lblTotalReg: UILabel!
    @IBOutlet weak var collectionViewAbsent: UICollectionView!
    @IBOutlet weak var lblAttendance: UILabel!
    @IBOutlet weak var lblMonth: UILabel!
    @IBOutlet weak var collectionViewLeave: UICollectionView!
    @IBOutlet weak var btnWish: UIButton!
    @IBOutlet weak var lblSendWish: UILabel!
    @IBOutlet weak var lblBirthName: UILabel!
    @IBOutlet weak var birthdayView: UIView!
    @IBOutlet weak var imageBirthday: UIImageView!
    @IBOutlet weak var tableViewAnno: UITableView!
    @IBOutlet weak var btnSeeall: UIButton!
    
    @IBOutlet weak var btnAnnoclose: UIButton!
    // MARK: - Dependencies
    private var viewModel: HomeViewModelProtocol = HomeViewModel()

    // Sample Data
    private let leaveActions: [(title: String, icon: String)] = [
        ("Apply leave", "apply"),
        ("Regularize", "edit"),
        ("Who's off", "off"),
        ("Birthday", "gift")
    ]
    
    private let absentRecords: [(count: String, title: String)] = [
        ("13", "Present"),
        ("1", "Absent"),
        ("1", "Half-day"),
        ("2", "Leave")
    ]
    
    private let announcements: [(title: String, category: String, content: String, date: String)] = [
        (
            title: "Annual Town Hall 2026",
            category: "General",
            content: "Join us for company-wide updates and Q&A session.",
            date: "28 Nov"
        ),
        (
            title: "Updated Leave Policy",
            category: "HR Policy",
            content: "Please review the updated leave and regularization guidelines.",
            date: "25 Nov"
        )
    ]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupCollectionViews()
        setupTableView()
        bindViewModel()
        updateAttendanceHeaderUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.fetchAttendanceStatus()
    }

    func configure(viewModel: HomeViewModelProtocol) {
        self.viewModel = viewModel
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        // Header Card & Stats
        headerCardView?.layer.cornerRadius = 16
        headerCardView?.clipsToBounds = true
        
        [checkInView, checkOutView, hoursView].forEach { view in
            view?.backgroundColor = UIColor.white.withAlphaComponent(0.12)
            view?.layer.cornerRadius = 10
            view?.clipsToBounds = true
        }
        lblStatus.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        btnCheckOut?.layer.cornerRadius = 10
        btnCheckOut?.clipsToBounds = true
        lblStatus.layer.cornerRadius = 12
        lblStatus.clipsToBounds = true
        
        // Attendance Information Card
        informationEmpView?.layer.cornerRadius = 14
        informationEmpView?.clipsToBounds = true
        
        // Birthday Card
        birthdayView?.layer.cornerRadius = 14
        birthdayView?.clipsToBounds = true
        
        btnWish?.layer.cornerRadius = 8
        btnWish?.clipsToBounds = true
        btnAnnoclose.layer.cornerRadius = 12
        btnAnnoclose.clipsToBounds = true
        
        lblAttendance.layer.cornerRadius = 12
        lblAttendance.clipsToBounds = true 
        
        if let giftImage = UIImage(named: "gift") {
            imageBirthday?.image = giftImage
        }
    }
    
    private func setupCollectionViews() {
        collectionViewLeave.delegate = self
        collectionViewLeave.dataSource = self
        
        collectionViewAbsent.delegate = self
        collectionViewAbsent.dataSource = self
    }
    
    private func setupTableView() {
        tableViewAnno.delegate = self
        tableViewAnno.dataSource = self
        tableViewAnno.isScrollEnabled = false
        tableViewAnno.register(UINib(nibName: "AnnouncementTableViewCell", bundle: nil),forCellReuseIdentifier: "AnnouncementTableViewCell")
    }

    private func bindViewModel() {
        viewModel.onStatusUpdated = { [weak self] in
            self?.updateAttendanceHeaderUI()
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

    private func updateAttendanceHeaderUI() {
        lblEmpName?.text = viewModel.greetingText
        lblEmpDesignation?.text = viewModel.employeeSubtitleText
        lblTodayDate?.text = viewModel.todayDateText
        lblStatus?.text = viewModel.statusBadgeText
        lblCheckInTime?.text = viewModel.checkInTimeText
        lblCheckOut?.text = viewModel.checkOutTimeText
        lblhourView?.text = viewModel.workingHoursText
        btnCheckOut?.setTitle(viewModel.punchButtonTitle, for: .normal)
        btnCheckOut?.isEnabled = viewModel.isPunchButtonEnabled
        btnCheckOut?.alpha = viewModel.isPunchButtonEnabled ? 1.0 : 0.65
    }

    private func navigateToLogin() {
        let targetStoryboard = storyboard ?? UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = targetStoryboard.instantiateViewController(withIdentifier: "LoginController") as? LoginController else { return }
        let navController = UINavigationController(rootViewController: loginVC)
        navController.setNavigationBarHidden(true, animated: false)
        setRootViewController(navController)
    }

    // MARK: - Actions
    @IBAction func btnCheckInAction(_ sender: Any) {
//        if let mainTabBar = self.tabBarController as? MainTabBarController {
//            mainTabBar.selectTab(.attendance)
//        } else if let tabBar = self.tabBarController {
//            tabBar.selectedIndex = 1
//        } else
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "AttendanceMarkController") as? AttendanceMarkController {
            navigationController?.pushViewController(vc, animated: true)
        }
        

    }
    
    @IBAction func btnWishAction(_ sender: Any) {
        print("Wish tapped")
    }
    
    @IBAction func btnSeeAllAction(_ sender: Any) {
        let vc = self.storyboard?.instantiateViewController(withIdentifier: "AnnouncementController") as? AnnouncementController
        navigationController?.pushViewController(vc!, animated: true)
    }
    @IBAction func btnNotificationAction(_ sender: Any) {
        let vc = self.storyboard?.instantiateViewController(withIdentifier: "NotificationController") as? NotificationController
        navigationController?.pushViewController(vc!, animated: true)

    }
}

// MARK: - UICollectionViewDataSource & UICollectionViewDelegateFlowLayout
extension ViewController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if collectionView == collectionViewLeave {
            return leaveActions.count
        } else if collectionView == collectionViewAbsent {
            return absentRecords.count
        }
        return 0
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if collectionView == collectionViewLeave {
            guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "LeaveApplyCollectionViewCell",for: indexPath) as? LeaveApplyCollectionViewCell else {return UICollectionViewCell()}
            let item = leaveActions[indexPath.item]
            cell.titleApply.text = item.title
            if let img = UIImage(named: item.icon) {
                cell.iconApply.image = img
            }
            return cell
        } else {
            guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "AbsentRecordCollectionViewCell",for: indexPath) as? AbsentRecordCollectionViewCell else {return UICollectionViewCell()}
            let item = absentRecords[indexPath.item]
            cell.titleLabel.text = item.count
            cell.subtitleLabel.text = item.title
            return cell
        }
    }
    
    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 90, height: 80)
    }
    
    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return 10
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView == collectionViewLeave {
            
            if indexPath.item == 0 {
                let vc = self.storyboard?.instantiateViewController(withIdentifier: "LeaveBalanceController") as! LeaveBalanceController
                vc.initialSegmentIndex = 1
                navigationController?.pushViewController(vc, animated: true)
            } else if indexPath.item == 1 {
                let vc = self.storyboard?.instantiateViewController(withIdentifier: "RegularizationController") as! RegularizationController
                navigationController?.pushViewController(vc, animated: true)

            } else if indexPath.item == 2 {
                let vc = self.storyboard?.instantiateViewController(withIdentifier: "TeamLeaveController") as! TeamLeaveController
                navigationController?.pushViewController(vc, animated: true)
            } else if indexPath.item == 3 {
                let vc = self.storyboard?.instantiateViewController(withIdentifier: "BirthdayController") as! BirthdayController
                navigationController?.pushViewController(vc, animated: true)
            }
        }
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate
extension ViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return announcements.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "AnnouncementTableViewCell",for: indexPath) as? AnnouncementTableViewCell else {return UITableViewCell()}
        let item = announcements[indexPath.row]
        cell.titleLabel.text = item.title
        cell.contentLabel.text = item.category
        cell.subTitleLabel.text = item.content
        cell.lblStatus.text = item.date
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 110
    }
}
