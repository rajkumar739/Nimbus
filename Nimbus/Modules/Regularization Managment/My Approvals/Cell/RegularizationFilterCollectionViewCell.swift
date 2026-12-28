//
//  RegularizationFilterCollectionViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 03/12/26.
//

import UIKit

class RegularizationFilterCollectionViewCell: UICollectionViewCell {
    
    static let reuseIdentifier = "RegularizationFilterCollectionViewCell"
    
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var lblTitle: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        lblTitle?.font = AppFonts.buttonSmall
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        if let containerView = containerView {
            containerView.setCornerRadius(18)
        }
    }
    
    func configure(title: String, isSelected: Bool) {
        lblTitle?.text = title
        if isSelected {
            containerView?.backgroundColor = AppColors.royalBlue
            containerView?.layer.borderWidth = 0
            lblTitle?.textColor = AppColors.textOnPrimary
        } else {
            containerView?.backgroundColor = AppColors.background
            containerView?.setBorder(width: 1, color: AppColors.border)
            lblTitle?.textColor = AppColors.textPrimary
        }
    }
}
