//
//  MainTabBarController.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// Root Tab Bar Controller hosting the 5 main sections of the Nimbus app:
/// 1. Home (`ViewController`)
/// 2. Attendance (`AttendanceController`)
/// 3. Leave (`LeaveViewController`)
/// 4. Holidays (`HolidaysViewController`)
/// 5. More (`MoreController`)
public class MainTabBarController: UITabBarController {
    
    // MARK: - Properties
    
    /// The custom tab bar view adhering strictly to the Nimbus design specification
    public let customTabBarView = CustomTabBarView()
    
    private var customTabBarBottomConstraint: NSLayoutConstraint?
    
    public override var selectedIndex: Int {
        didSet {
            customTabBarView.selectTab(at: selectedIndex, animated: true)
        }
    }
    
    public override var selectedViewController: UIViewController? {
        didSet {
            if let vc = selectedViewController, let index = viewControllers?.firstIndex(of: vc) {
                customTabBarView.selectTab(at: index, animated: true)
            }
        }
    }
    
    // MARK: - Lifecycle
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        setupViewControllers()
        setupCustomTabBar()
    }
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Ensure default UIKit tab bar stays hidden
        tabBar.isHidden = true
    }
    
    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Bring custom bar to front of any added subviews
        view.bringSubviewToFront(customTabBarView)
        tabBar.isHidden = true
    }
    
    // MARK: - Setup View Controllers
    
    private func setupViewControllers() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        // 1. Home Tab (`ViewController`)
        var homeVC: UIViewController?
        if let existing = viewControllers?.first(where: { $0 is ViewController || ($0 as? UINavigationController)?.viewControllers.first is ViewController }) {
            homeVC = (existing as? UINavigationController)?.viewControllers.first ?? existing
        } else if let storyboardHome = storyboard.instantiateViewController(withIdentifier: "ViewController") as? ViewController {
            homeVC = storyboardHome
        }
        let finalHomeVC = homeVC ?? ViewController()
        let homeNav = (finalHomeVC.navigationController != nil && finalHomeVC.navigationController?.viewControllers.first == finalHomeVC)
            ? finalHomeVC.navigationController!
            : UINavigationController(rootViewController: finalHomeVC)
        homeNav.isNavigationBarHidden = true
        
        // 2. Attendance Tab (`AttendanceController`)
        var attendanceVC: UIViewController?
        if let existing = viewControllers?.first(where: { $0 is AttendanceController || ($0 as? UINavigationController)?.viewControllers.first is AttendanceController }) {
            attendanceVC = (existing as? UINavigationController)?.viewControllers.first ?? existing
        } else if let storyboardAttendance = storyboard.instantiateViewController(withIdentifier: "AttendanceController") as? AttendanceController {
            attendanceVC = storyboardAttendance
        }
        let finalAttendanceVC = attendanceVC ?? AttendanceController()
        let attendanceNav = (finalAttendanceVC.navigationController != nil && finalAttendanceVC.navigationController?.viewControllers.first == finalAttendanceVC)
            ? finalAttendanceVC.navigationController!
            : UINavigationController(rootViewController: finalAttendanceVC)
        attendanceNav.isNavigationBarHidden = true
        
        // 3. Leave Tab (`LeaveBalanceController` from storyboard or fallback `LeaveViewController`)
        var leaveVC: UIViewController?
        if let existing = viewControllers?.first(where: { $0 is LeaveBalanceController || ($0 as? UINavigationController)?.viewControllers.first is LeaveBalanceController }) {
            leaveVC = (existing as? UINavigationController)?.viewControllers.first ?? existing
        } else if let storyboardLeave = storyboard.instantiateViewController(withIdentifier: "LeaveBalanceController") as? LeaveBalanceController {
            leaveVC = storyboardLeave
        }
        let finalLeaveVC = leaveVC ?? LeaveViewController()
        let leaveNav = (finalLeaveVC.navigationController != nil && finalLeaveVC.navigationController?.viewControllers.first == finalLeaveVC)
            ? finalLeaveVC.navigationController!
            : UINavigationController(rootViewController: finalLeaveVC)
        leaveNav.isNavigationBarHidden = true
        
        // 4. Holidays Tab (`HoildayController` from storyboard or fallback `HolidaysViewController`)
        var holidaysVC: UIViewController?
        if let existing = viewControllers?.first(where: { $0 is HoildayController || ($0 as? UINavigationController)?.viewControllers.first is HoildayController }) {
            holidaysVC = (existing as? UINavigationController)?.viewControllers.first ?? existing
        } else if let storyboardHolidays = storyboard.instantiateViewController(withIdentifier: "HoildayController") as? HoildayController {
            holidaysVC = storyboardHolidays
        }
        let finalHolidaysVC = holidaysVC ?? HolidaysViewController()
        let holidaysNav = (finalHolidaysVC.navigationController != nil && finalHolidaysVC.navigationController?.viewControllers.first == finalHolidaysVC)
            ? finalHolidaysVC.navigationController!
            : UINavigationController(rootViewController: finalHolidaysVC)
        holidaysNav.isNavigationBarHidden = true
        
        // 5. More Tab (`MoreController` from storyboard or fallback `MoreController`)
        var moreVC: UIViewController?
        if let existing = viewControllers?.first(where: { $0 is MoreController || ($0 as? UINavigationController)?.viewControllers.first is MoreController }) {
            moreVC = (existing as? UINavigationController)?.viewControllers.first ?? existing
        } else if let storyboardMore = storyboard.instantiateViewController(withIdentifier: "MoreController") as? MoreController {
            moreVC = storyboardMore
        }
        let finalMoreVC = moreVC ?? MoreController()
        let moreNav = (finalMoreVC.navigationController != nil && finalMoreVC.navigationController?.viewControllers.first == finalMoreVC)
            ? finalMoreVC.navigationController!
            : UINavigationController(rootViewController: finalMoreVC)
        moreNav.isNavigationBarHidden = true
        
        // Attach all navigation controllers to UITabBarController
        viewControllers = [homeNav, attendanceNav, leaveNav, holidaysNav, moreNav]
        
        // Allow content to extend naturally, insetting safe area so scrollviews stop cleanly above tab bar
        additionalSafeAreaInsets.bottom = CustomTabBarView.defaultContentHeight
    }
    
    // MARK: - Custom Tab Bar Setup
    
    private func setupCustomTabBar() {
        tabBar.isHidden = true
        customTabBarView.delegate = self
        view.addSubview(customTabBarView)
        
        let bottomConstraint = customTabBarView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        self.customTabBarBottomConstraint = bottomConstraint
        
        NSLayoutConstraint.activate([
            customTabBarView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            customTabBarView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomConstraint
        ])
        
        customTabBarView.onTabSelected = { [weak self] index in
            guard let self = self else { return }
            self.switchToTab(index: index)
        }
    }
    
    // MARK: - Tab Switching
    
    private func switchToTab(index: Int) {
        guard let viewControllers = viewControllers, index < viewControllers.count else { return }
        
        if selectedIndex == index {
            // If already on the same tab, pop to root of its navigation controller
            if let nav = viewControllers[index] as? UINavigationController {
                nav.popToRootViewController(animated: true)
            }
        } else {
            super.selectedIndex = index
        }
    }
    
    /// Public convenience helper to switch tab programmatically
    public func selectTab(_ tab: CustomTabBarItem, animated: Bool = true) {
        guard tab.rawValue < (viewControllers?.count ?? 0) else { return }
        switchToTab(index: tab.rawValue)
        customTabBarView.selectTab(at: tab.rawValue, animated: animated)
    }
    
    // MARK: - Tab Bar Visibility Toggle (for push screens)
    
    public override func setTabBarHidden(_ hidden: Bool, animated: Bool = true) {
        let translationY = hidden ? CustomTabBarView.totalHeight : 0
        
        let updates = {
            self.customTabBarView.transform = hidden ? CGAffineTransform(translationX: 0, y: translationY) : .identity
            self.additionalSafeAreaInsets.bottom = hidden ? 0 : CustomTabBarView.defaultContentHeight
        }
        
        if animated {
            UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseInOut], animations: updates)
        } else {
            updates()
        }
    }
}

// MARK: - CustomTabBarViewDelegate

extension MainTabBarController: CustomTabBarViewDelegate {
    public func customTabBarView(_ tabBarView: CustomTabBarView, didSelectTabAt index: Int) {
        switchToTab(index: index)
    }
}
