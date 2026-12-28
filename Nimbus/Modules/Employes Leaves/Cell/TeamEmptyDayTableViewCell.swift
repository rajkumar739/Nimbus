//
//  TeamEmptyDayTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

class TeamEmptyDayTableViewCell: UITableViewCell {
    
    static let reuseIdentifier = "TeamEmptyDayCell"
    
    @IBOutlet weak var viewContainer: UIView!
    @IBOutlet weak var lblMessage: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        viewContainer.setCornerRadius(18)
    }
    
    func configure(message: String) {
        lblMessage.text = message
    }
}
