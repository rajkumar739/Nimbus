//
//  HistroyLeaveCollectionViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 29/12/26.
//

import UIKit

class HistroyLeaveCollectionViewCell: UICollectionViewCell {

    static let reuseIdentifier = "HistroyLeaveCollectionViewCell"

    @IBOutlet weak var viewBack: UIView!
    @IBOutlet weak var lblBroder: UILabel!
    @IBOutlet weak var iconTap: UIImageView!
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var iconPerson: UIImageView!

    private var currentState: ApprovalStepState = .upcoming

    override func awakeFromNib() {
        super.awakeFromNib()
        setupStyling()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        applyCircularCornerRadius()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            iconPerson?.layer.borderColor = LeaveApproverVisualHelper.borderColor(for: currentState).cgColor
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        iconPerson?.cancelImageLoad()
        iconPerson?.image = nil
        iconTap?.isHidden = true
        iconTap?.image = nil
        lblTitle?.text = nil
        lblBroder?.isHidden = false
        currentState = .upcoming
    }

    private func setupStyling() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        viewBack?.backgroundColor = .clear

        iconPerson?.clipsToBounds = true
        iconPerson?.backgroundColor = AppColors.surfaceSecondary
        iconPerson?.layer.borderWidth = 2.0

        iconTap?.clipsToBounds = true
        iconTap?.contentMode = .scaleAspectFit
        iconTap?.backgroundColor = AppColors.background

        lblTitle?.backgroundColor = .clear
        lblTitle?.font = AppFonts.custom(.medium, size: 11)
        lblTitle?.textAlignment = .center
        lblTitle?.numberOfLines = 2
        lblTitle?.lineBreakMode = .byTruncatingTail
        lblTitle?.adjustsFontSizeToFitWidth = true
        lblTitle?.minimumScaleFactor = 0.78
        lblTitle?.textColor = AppColors.textPrimary

        lblBroder?.layer.cornerRadius = 1
        lblBroder?.clipsToBounds = true

        applyCircularCornerRadius()
    }

    private func applyCircularCornerRadius() {
        if let iconPerson = iconPerson {
            let radius = min(iconPerson.bounds.width, iconPerson.bounds.height) / 2
            iconPerson.layer.cornerRadius = radius > 0 ? radius : 20
        }
        if let iconTap = iconTap {
            let radius = min(iconTap.bounds.width, iconTap.bounds.height) / 2
            iconTap.layer.cornerRadius = radius > 0 ? radius : 8
        }
    }

    func configure(with item: LeaveApprovalStepItem, isLast: Bool) {
        currentState = item.state
        lblTitle?.text = item.title

        LeaveApproverVisualHelper.configureAvatarImageView(iconPerson, from: item.imageURL)
        applyStateStyling(item.state)

        lblBroder?.isHidden = isLast
        setNeedsLayout()
    }

    private func applyStateStyling(_ state: ApprovalStepState) {
        iconPerson?.layer.borderColor = LeaveApproverVisualHelper.borderColor(for: state).cgColor
        LeaveApproverVisualHelper.applyBadgeAndLine(
            for: state,
            badgeView: iconTap,
            connectorView: lblBroder
        )

        switch state {
        case .completed:
            lblTitle?.textColor = AppColors.textPrimary
        case .current:
            lblTitle?.textColor = AppColors.royalBlue
        case .rejected:
            lblTitle?.textColor = AppColors.highText
        case .upcoming:
            lblTitle?.textColor = AppColors.textSecondary
        }
    }
}
