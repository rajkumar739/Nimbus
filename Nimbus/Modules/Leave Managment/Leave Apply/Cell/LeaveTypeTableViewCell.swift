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
        lblLeaveType?.font = AppFonts.custom(.medium, size: 14)
        lblLeaveType?.textColor = AppColors.textPrimary
        lblBalance?.font = AppFonts.custom(.semiBold, size: 13)
        lblBalance?.textColor = AppColors.textSecondary
        lblBalance?.textAlignment = .right
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        lblLeaveType?.text = nil
        lblBalance?.text = nil
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    func configure(title: String, balance: String? = nil, isSelected: Bool) {
        lblLeaveType?.text = title
        lblLeaveType?.font = AppFonts.custom(isSelected ? .semiBold : .medium, size: 14)
        lblLeaveType?.textColor = isSelected ? AppColors.royalBlue : AppColors.textPrimary

        let trimmedBalance = balance?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedBalance = (trimmedBalance?.isEmpty == false) ? trimmedBalance! : "0"
        lblBalance?.text = "\(resolvedBalance) days"
        lblBalance?.font = AppFonts.custom(.semiBold, size: 13)
        lblBalance?.textColor = isSelected ? AppColors.royalBlue : AppColors.textSecondary

        backgroundColor = isSelected ? AppColors.textBackground : .clear
        contentView.backgroundColor = .clear
    }
}
