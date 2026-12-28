//
//  ProfileDetailCollectionViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import UIKit

class ProfileDetailCollectionViewCell: UICollectionViewCell {
    
    static let reuseIdentifier = "ProfileDetailCollectionViewCell"
    
    // MARK: - Outlets
    
    @IBOutlet weak var documentImageView: UIImageView!
    @IBOutlet weak var lblDocumentName: UILabel!
    @IBOutlet weak var lblStatus: UILabel!
    @IBOutlet weak var lblSeparator: UILabel?
    
    // MARK: - Lifecycle
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        lblStatus.setCornerRadius(lblStatus.bounds.height / 2)
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        documentImageView.clipsToBounds = true
        lblDocumentName.textColor = AppColors.textPrimary
        lblDocumentName.adjustsFontSizeToFitWidth = true
        lblSeparator?.backgroundColor = AppColors.separator
    }
    // MARK: - Configuration
    
    func configure(with item: ProfileVerificationItem, showSeparator: Bool) {
        documentImageView.image = UIImage(named: item.imageName)
        lblDocumentName.text = item.title
        lblStatus.text = item.status.title
        lblStatus.textColor = item.status.textColor
        lblStatus.backgroundColor = item.status.backgroundColor
        lblSeparator?.isHidden = !showSeparator
    }
}
