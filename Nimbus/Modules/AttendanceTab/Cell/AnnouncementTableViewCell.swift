//
//  AnnouncementTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 27/11/26.
//

import UIKit

class AnnouncementTableViewCell: UITableViewCell {

    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var contentLabel: UILabel!
    @IBOutlet weak var subTitleLabel: UILabel!
    @IBOutlet weak var lblStatus: UILabel!
    @IBOutlet weak var mainView: UIView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        mainView.layer.cornerRadius = 12
//        mainView.layer.borderWidth = 1
//        mainView.layer.borderColor = UIColor.systemGray5.cgColor
        mainView.clipsToBounds = true
        
        lblStatus.layer.cornerRadius = 12
        lblStatus.clipsToBounds = true
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
}
