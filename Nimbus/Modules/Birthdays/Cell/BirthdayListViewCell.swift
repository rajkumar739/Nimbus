//
//  BirthdayListViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 15/12/26.
//

import UIKit

class BirthdayListViewCell: UITableViewCell {

    static let reuseIdentifier = "BirthdayListViewCell"

    @IBOutlet weak var lblName: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    func configure(title: String, isSelected: Bool) {
        lblName?.text = title
        lblName?.font = isSelected ? AppFonts.subheadlineBold : AppFonts.subheadline
        lblName?.textColor = isSelected ? AppColors.textOnPrimary : AppColors.textPrimary
        backgroundColor = isSelected ? AppColors.buttonPrimary : AppColors.cardSurface
        contentView.backgroundColor = isSelected ? AppColors.buttonPrimary : AppColors.cardSurface
        tintColor = AppColors.textOnPrimary
    }

}
