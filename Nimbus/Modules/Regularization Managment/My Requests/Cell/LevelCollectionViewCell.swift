//
//  LevelCollectionViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 21/12/26.
//

import UIKit

struct LevelStepDisplayItem {
    let title: String
    let imageURL: String?
    let state: ApprovalStepState
}

class LevelCollectionViewCell: UICollectionViewCell {

    static let reuseIdentifier = "LevelCollectionViewCell"

    @IBOutlet weak var imageView: UIImageView!
    @IBOutlet weak var topIcon: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var lbllevel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        setupStyling()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        applyCircularCornerRadius()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageView?.cancelImageLoad()
        imageView?.image = nil
        titleLabel?.text = nil
        lbllevel?.isHidden = false
    }

    private func setupStyling() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        imageView?.clipsToBounds = true
        imageView?.backgroundColor = AppColors.surfaceSecondary
        imageView?.layer.borderWidth = 1.5

        topIcon?.clipsToBounds = true
        topIcon?.contentMode = .scaleAspectFit
        topIcon?.backgroundColor = .white

        titleLabel?.backgroundColor = .clear
        titleLabel?.font = AppFonts.custom(.medium, size: 11)
        titleLabel?.textAlignment = .center
        titleLabel?.textColor = AppColors.textPrimary

        lbllevel?.layer.cornerRadius = 1
        lbllevel?.clipsToBounds = true

        applyCircularCornerRadius()
    }

    private func applyCircularCornerRadius() {
        if let imageView = imageView {
            let radius = min(imageView.bounds.width, imageView.bounds.height) / 2
            imageView.layer.cornerRadius = radius > 0 ? radius : 20
        }
        if let topIcon = topIcon {
            let radius = min(topIcon.bounds.width, topIcon.bounds.height) / 2
            topIcon.layer.cornerRadius = radius > 0 ? radius : 7.5
        }
    }

    func configure(with item: LevelStepDisplayItem, isLast: Bool) {
        titleLabel?.text = item.title

        let placeholderImage = UIImage(systemName: "person.fill")
        if let urlString = item.imageURL?.trimmingCharacters(in: .whitespacesAndNewlines),
           !urlString.isEmpty {
            imageView?.contentMode = .scaleAspectFill
            imageView?.tintColor = AppColors.textSecondary
            imageView?.setImage(from: urlString, placeholder: placeholderImage)
        } else {
            imageView?.cancelImageLoad()
            imageView?.contentMode = .center
            imageView?.image = placeholderImage
            imageView?.tintColor = AppColors.textSecondary
        }

        switch item.state {
        case .completed:
            imageView?.layer.borderColor = AppColors.approvedGreen.cgColor
            topIcon?.isHidden = false
            topIcon?.image = UIImage(systemName: "checkmark.circle.fill")
            topIcon?.tintColor = AppColors.approvedGreen
            titleLabel?.textColor = AppColors.textPrimary
            lbllevel?.backgroundColor = AppColors.approvedGreen

        case .current:
            imageView?.layer.borderColor = AppColors.royalBlue.cgColor
            topIcon?.isHidden = false
            topIcon?.image = UIImage(systemName: "clock.fill")
            topIcon?.tintColor = AppColors.royalBlue
            titleLabel?.textColor = AppColors.royalBlue
            lbllevel?.backgroundColor = AppColors.border

        case .rejected:
            imageView?.layer.borderColor = AppColors.highText.cgColor
            topIcon?.isHidden = false
            topIcon?.image = UIImage(systemName: "xmark.circle.fill")
            topIcon?.tintColor = AppColors.highText
            titleLabel?.textColor = AppColors.highText
            lbllevel?.backgroundColor = AppColors.border

        case .upcoming:
            imageView?.layer.borderColor = AppColors.border.cgColor
            topIcon?.isHidden = true
            titleLabel?.textColor = AppColors.textSecondary
            lbllevel?.backgroundColor = AppColors.border
        }

        lbllevel?.isHidden = isLast
        setNeedsLayout()
        layoutIfNeeded()
    }
}
