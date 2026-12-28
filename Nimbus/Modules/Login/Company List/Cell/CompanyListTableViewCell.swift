//
//  CompanyListTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import UIKit

class CompanyListTableViewCell: UITableViewCell {

    static let reuseIdentifier = "CompanyListTableViewCell"

    @IBOutlet weak var lblTitle: UILabel!

    private let cardView = UIView()
    private let iconContainerView = UIView()
    private let iconImageView = UIImageView()

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        lblTitle.text = nil
        applySelectionStyle(isSelected: false)
    }

    func configure(with company: LoginCompany, isSelected: Bool) {
        let name = company.companyName?.trimmingCharacters(in: .whitespacesAndNewlines)
        lblTitle.text = (name?.isEmpty == false) ? name : "Unknown Company"
        applySelectionStyle(isSelected: isSelected)
    }

    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        // Remove storyboard's tight edge/fixed-height constraints on lblTitle so card padding and multi-line wrapping work cleanly.
        let titleConstraintsToRemove = contentView.constraints.filter {
            $0.firstItem === lblTitle || $0.secondItem === lblTitle
        }
        NSLayoutConstraint.deactivate(titleConstraintsToRemove)
        let labelHeightConstraints = lblTitle.constraints.filter { $0.firstAttribute == .height }
        NSLayoutConstraint.deactivate(labelHeightConstraints)

        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.backgroundColor = AppColors.surface
        cardView.setCornerRadius(AppConstants.UI.cornerRadiusMedium)
        cardView.setBorder(width: 1, color: AppColors.border)

        iconContainerView.translatesAutoresizingMaskIntoConstraints = false
        iconContainerView.backgroundColor = AppColors.textBackground
        iconContainerView.setCornerRadius(10)

        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.image = UIImage(systemName: "building.2.fill")
        iconImageView.tintColor = AppColors.royalBlue
        iconImageView.contentMode = .scaleAspectFit

        lblTitle.translatesAutoresizingMaskIntoConstraints = false
        lblTitle.font = AppFonts.subheadlineMedium
        lblTitle.textColor = AppColors.textPrimary
        lblTitle.numberOfLines = 0
        lblTitle.lineBreakMode = .byWordWrapping

        contentView.insertSubview(cardView, at: 0)
        cardView.addSubviews(iconContainerView, lblTitle)
        iconContainerView.addSubview(iconImageView)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),

            iconContainerView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            iconContainerView.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            iconContainerView.widthAnchor.constraint(equalToConstant: 40),
            iconContainerView.heightAnchor.constraint(equalToConstant: 40),

            iconImageView.centerXAnchor.constraint(equalTo: iconContainerView.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconContainerView.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 20),
            iconImageView.heightAnchor.constraint(equalToConstant: 20),

            lblTitle.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 14),
            lblTitle.leadingAnchor.constraint(equalTo: iconContainerView.trailingAnchor, constant: 12),
            lblTitle.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -14),
            lblTitle.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -14),
            lblTitle.heightAnchor.constraint(greaterThanOrEqualToConstant: 24)
        ])

        applySelectionStyle(isSelected: false)
    }

    private func applySelectionStyle(isSelected: Bool) {
        if isSelected {
            cardView.backgroundColor = AppColors.textBackground
            cardView.setBorder(width: 1.5, color: AppColors.royalBlue)
            iconContainerView.backgroundColor = AppColors.royalBlue
            iconImageView.tintColor = AppColors.textOnPrimary
        } else {
            cardView.backgroundColor = AppColors.surface
            cardView.setBorder(width: 1, color: AppColors.border)
            iconContainerView.backgroundColor = AppColors.textBackground
            iconImageView.tintColor = AppColors.royalBlue
        }
    }
}
