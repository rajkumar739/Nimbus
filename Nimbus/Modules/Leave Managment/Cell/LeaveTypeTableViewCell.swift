//
//  LeaveTypeTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 30/11/26.
//

import UIKit

class LeaveTypeTableViewCell: UITableViewCell {
    @IBOutlet weak var lblLeaveType: UILabel!
    @IBOutlet weak var lblBalance: UILabel! 

    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        lblLeaveType.font = AppFonts.custom(.medium, size: 14)
        lblLeaveType.textColor = AppColors.textPrimary
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    func configure(title: String, isSelected: Bool) {
        lblLeaveType.text = title
        lblLeaveType.font = AppFonts.custom(isSelected ? .semiBold : .medium, size: 14)
        lblLeaveType.textColor = isSelected ? AppColors.royalBlue : AppColors.textPrimary
        backgroundColor = isSelected ? UIColor(hex: "#EEF2FF") : .clear
        contentView.backgroundColor = .clear
    }

}
