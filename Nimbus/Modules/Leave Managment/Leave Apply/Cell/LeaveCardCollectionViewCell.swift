//
//  LeaveCardCollectionViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 18/12/26.
//

import UIKit

public struct LeaveBalanceCardItem: Equatable {
    public let title: String
    public let balance: String
    public let iconName: String

    public init(title: String, balance: String, iconName: String) {
        self.title = title
        self.balance = balance
        self.iconName = iconName
    }
}

class LeaveCardCollectionViewCell: UICollectionViewCell {

    static let reuseIdentifier = "LeaveCardCollectionViewCell"

    @IBOutlet weak var viewMain: UIView!
    @IBOutlet weak var imageIcon: UIImageView!
    @IBOutlet weak var lblLeaveType: UILabel!
    @IBOutlet weak var lblBalance: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageIcon.image = nil
        lblLeaveType.text = nil
        lblBalance.text = nil
    }

    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        viewMain.backgroundColor = AppColors.cardSurface
        viewMain.setCornerRadius(14)
        viewMain.setBorder(width: 1, color: AppColors.border)
        imageIcon.contentMode = .scaleAspectFit
        lblLeaveType.textColor = AppColors.textSecondary
        lblLeaveType.numberOfLines = 2
        lblLeaveType.lineBreakMode = .byWordWrapping
        lblLeaveType.adjustsFontSizeToFitWidth = true
        lblLeaveType.minimumScaleFactor = 0.8

        lblBalance.font = AppFonts.custom(.bold, size: 18)
        lblBalance.textColor = AppColors.textPrimary
        lblBalance.adjustsFontSizeToFitWidth = true
        lblBalance.minimumScaleFactor = 0.75
    }

    func configure(with item: LeaveBalanceCardItem) {
        lblLeaveType.text = item.title
        lblBalance.text = "\(item.balance) days"
        imageIcon.image = UIImage(named: item.iconName)
    }
}
