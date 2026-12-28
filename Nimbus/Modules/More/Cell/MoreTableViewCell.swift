//
//  MoreTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import UIKit

enum MoreRowStyle {
    case profileHeader(initials: String)
    case action(iconName: String, iconTint: UIColor, iconBackground: UIColor, titleColor: UIColor, showArrow: Bool)
    case faceRegistration(iconName: String, isRegistered: Bool)
}

class MoreTableViewCell: UITableViewCell {

    static let reuseIdentifier = "MoreTableViewCell"

    @IBOutlet weak var viewBottom: UIView!
    @IBOutlet weak var viewImage: UIView!
    @IBOutlet weak var imageIcon: UIImageView!
    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblSubTitle: UILabel!
    @IBOutlet weak var btnArrow: UIButton!

    private let initialsLabel = UILabel()

    private var iconWidthConstraint: NSLayoutConstraint?
    private var iconHeightConstraint: NSLayoutConstraint?
    private var stackTrailingToArrowConstraint: NSLayoutConstraint?
    private var stackTrailingToCardConstraint: NSLayoutConstraint?

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        lblTitle.text = nil
        lblSubTitle.text = nil
        imageIcon.image = nil
        initialsLabel.text = nil
        initialsLabel.isHidden = true
        imageIcon.isHidden = false
        btnArrow.isHidden = false
    }

    func configure(title: String, subtitle: String, style: MoreRowStyle) {
        lblTitle.text = title
        lblSubTitle.text = subtitle

        switch style {
        case .profileHeader(let initials):
            updateIconSize(48)
            viewImage.backgroundColor = UIColor(hex: "#7C3AED")
            viewImage.setCornerRadius(24)
            imageIcon.isHidden = true
            initialsLabel.isHidden = false
            initialsLabel.text = initials

            lblTitle.textColor = AppColors.textPrimary
            lblSubTitle.textColor = AppColors.textSecondary
            btnArrow.isHidden = true
            activateTrailingConstraint(stackTrailingToCardConstraint)

        case .action(let iconName, let iconTint, let iconBackground, let titleColor, let showArrow):
            updateIconSize(42)
            viewImage.backgroundColor = iconBackground
            viewImage.setCornerRadius(12)
            initialsLabel.isHidden = true
            imageIcon.isHidden = false
            imageIcon.image = (UIImage(named: iconName) ?? UIImage(systemName: iconName))?.withRenderingMode(.alwaysTemplate)
            imageIcon.tintColor = iconTint

            lblTitle.textColor = titleColor
            lblSubTitle.textColor = AppColors.textSecondary
            btnArrow.isHidden = !showArrow
            activateTrailingConstraint(showArrow ? stackTrailingToArrowConstraint : stackTrailingToCardConstraint)

        case .faceRegistration(let iconName, _):
            updateIconSize(42)
            viewImage.backgroundColor = AppColors.tealTint
            viewImage.setCornerRadius(12)
            initialsLabel.isHidden = true
            imageIcon.isHidden = false
            imageIcon.image = (UIImage(named: iconName) ?? UIImage(systemName: iconName))?.withRenderingMode(.alwaysTemplate)
            imageIcon.tintColor = AppColors.royalBlue

            lblTitle.textColor = AppColors.textPrimary
            lblSubTitle.textColor = AppColors.textSecondary
            btnArrow.isHidden = true
            activateTrailingConstraint(stackTrailingToCardConstraint)
        }
    }

    // MARK: - Private Setup

    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        viewBottom.backgroundColor = AppColors.cardSurface
        viewBottom.setCornerRadius(16)

        btnArrow.isUserInteractionEnabled = false
        btnArrow.tintColor = AppColors.textSecondary

        // Keep storyboard fonts untouched; allow multi-line subtitle wrapping cleanly.
        lblTitle.numberOfLines = 1
        lblSubTitle.numberOfLines = 0
        lblSubTitle.lineBreakMode = .byWordWrapping
        lblSubTitle.textColor = AppColors.textSecondary

        if let textStack = lblTitle.superview as? UIStackView {
            textStack.distribution = .fill
            textStack.spacing = 4
        }

        initialsLabel.translatesAutoresizingMaskIntoConstraints = false
        initialsLabel.textColor = AppColors.textOnPrimary
        initialsLabel.textAlignment = .center
        initialsLabel.font = AppFonts.custom(.bold, size: 17)
        initialsLabel.isHidden = true
        viewImage.addSubview(initialsLabel)

        setupLayoutConstraints()
    }

    private func setupLayoutConstraints() {
        iconWidthConstraint = viewImage.constraints.first { $0.firstAttribute == .width }
        iconHeightConstraint = viewImage.constraints.first { $0.firstAttribute == .height }

        // Adjust card outer margins slightly for balanced card spacing.
        for constraint in contentView.constraints where constraint.firstItem === viewBottom || constraint.secondItem === viewBottom {
            switch (constraint.firstAttribute, constraint.secondAttribute) {
            case (.top, .top), (.bottom, .bottom):
                constraint.constant = 7
            case (.leading, .leading), (.trailing, .trailing):
                constraint.constant = 16
            default:
                break
            }
        }

        // Remove storyboard vertical-only icon/stack constraints that lack a bottom anchor on viewBottom,
        // and replace imageIcon edge constraints with centered sizing so viewImage can resize cleanly.
        let textStack = lblTitle.superview
        let constraintsToDeactivate = viewBottom.constraints.filter { constraint in
            let involvesStack = (constraint.firstItem === textStack || constraint.secondItem === textStack)
            let involvesImageTop = (constraint.firstItem === viewImage && constraint.firstAttribute == .top)
            let involvesArrowCenter = (constraint.firstItem === btnArrow && constraint.firstAttribute == .centerY)
            return involvesStack || involvesImageTop || involvesArrowCenter
        }
        NSLayoutConstraint.deactivate(constraintsToDeactivate)

        let imageEdgeConstraints = viewImage.constraints.filter {
            $0.firstItem === imageIcon || $0.secondItem === imageIcon
        }
        NSLayoutConstraint.deactivate(imageEdgeConstraints)
        let imageSizeConstraints = imageIcon.constraints.filter {
            $0.firstAttribute == .width || $0.firstAttribute == .height
        }
        NSLayoutConstraint.deactivate(imageSizeConstraints)

        var constraints: [NSLayoutConstraint] = [
            initialsLabel.centerXAnchor.constraint(equalTo: viewImage.centerXAnchor),
            initialsLabel.centerYAnchor.constraint(equalTo: viewImage.centerYAnchor),

            imageIcon.centerXAnchor.constraint(equalTo: viewImage.centerXAnchor),
            imageIcon.centerYAnchor.constraint(equalTo: viewImage.centerYAnchor),
            imageIcon.widthAnchor.constraint(equalToConstant: 22),
            imageIcon.heightAnchor.constraint(equalToConstant: 22),

            viewImage.centerYAnchor.constraint(equalTo: viewBottom.centerYAnchor),
            viewImage.topAnchor.constraint(greaterThanOrEqualTo: viewBottom.topAnchor, constant: 16),
            viewImage.bottomAnchor.constraint(lessThanOrEqualTo: viewBottom.bottomAnchor, constant: -16),

            btnArrow.centerYAnchor.constraint(equalTo: viewBottom.centerYAnchor)
        ]

        if let textStack = textStack {
            textStack.translatesAutoresizingMaskIntoConstraints = false
            constraints.append(contentsOf: [
                textStack.leadingAnchor.constraint(equalTo: viewImage.trailingAnchor, constant: 16),
                textStack.centerYAnchor.constraint(equalTo: viewBottom.centerYAnchor),
                textStack.topAnchor.constraint(greaterThanOrEqualTo: viewBottom.topAnchor, constant: 16),
                textStack.bottomAnchor.constraint(lessThanOrEqualTo: viewBottom.bottomAnchor, constant: -16)
            ])

            let toArrow = textStack.trailingAnchor.constraint(equalTo: btnArrow.leadingAnchor, constant: -12)
            let toCard = textStack.trailingAnchor.constraint(equalTo: viewBottom.trailingAnchor, constant: -16)

            stackTrailingToArrowConstraint = toArrow
            stackTrailingToCardConstraint = toCard
        }

        NSLayoutConstraint.activate(constraints)
        activateTrailingConstraint(stackTrailingToArrowConstraint)
    }

    private func updateIconSize(_ size: CGFloat) {
        iconWidthConstraint?.constant = size
        iconHeightConstraint?.constant = size
    }

    private func activateTrailingConstraint(_ target: NSLayoutConstraint?) {
        stackTrailingToArrowConstraint?.isActive = false
        stackTrailingToCardConstraint?.isActive = false
        target?.isActive = true
    }
}
