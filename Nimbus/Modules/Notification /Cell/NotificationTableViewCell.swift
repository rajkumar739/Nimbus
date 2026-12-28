//
//  NotificationTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 05/12/26.
//

import UIKit

class NotificationTableViewCell: UITableViewCell {

    @IBOutlet weak var viewNotification: UIView!
    @IBOutlet weak var lblSubTitle: UILabel!
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblDate: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        setupUI()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
    func setupUI(){
        viewNotification.setCornerRadius(12)
    }

}
