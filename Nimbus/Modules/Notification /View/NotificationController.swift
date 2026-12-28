//
//  NotificationController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 05/12/26.
//

import UIKit

class NotificationController: UIViewController {

    @IBOutlet weak var viewNavigation: CommonNavigationBar!
    @IBOutlet weak var tableViewNotification: UITableView!
    
    private let notificationArray: [NotificationModel] = [
        
        NotificationModel(title: "Regularization approved", subTitle: "Kavya Menon approved your request for 12 Nov.", date: "28Nov"),
        NotificationModel(title: "Regularization approved", subTitle: "Kavya Menon approved your request for 12 Nov.", date: "28Nov"),
        NotificationModel(title: "Regularization approved", subTitle: "Kavya Menon approved your request for 12 Nov.", date: "28Nov")

    ]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        tableViewNotification.delegate = self
        tableViewNotification.dataSource = self
        setupNavigationBar()
    }
    
    private func setupNavigationBar() {
        if let navBarView = viewNavigation {
            navBarView.configure(
                title: "Notifications",
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                })
        } else {
            CommonNavigationBar.attach(
                to: self,
                title: "Notifications",
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                })
        }
    }
    private func handleBackAction() {
        if let nav = navigationController, nav.viewControllers.first != self {
            nav.popViewController(animated: true)
        } else if presentingViewController != nil {
            dismiss(animated: true)
        }
    }
}
extension NotificationController : UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return notificationArray.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell =  tableView.dequeueReusableCell(withIdentifier: "NotificationTableViewCell", for: indexPath) as! NotificationTableViewCell
        let data = notificationArray[indexPath.row]
        
        cell.lblDate.text = data.date
        cell.lblTitle.text =  data.title
        cell.lblSubTitle.text = data.subTitle
        return cell
    }
    
    
}
