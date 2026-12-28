//
//  RegularizationHistoryTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 03/12/26.
//

import UIKit

class RegularizationHistoryTableViewCell: UITableViewCell {

    static let reuseIdentifier = "RegularizationHistoryTableViewCell"

    @IBOutlet weak var approveView: UIView!
    @IBOutlet weak var lblDesignation: UILabel!
    @IBOutlet weak var lblCheckIN: UILabel!
    @IBOutlet weak var lblReguStatus: UILabel!
    @IBOutlet weak var lblReasonForgot: UILabel!

    @IBOutlet weak var lblAttendanceDate: UILabel!
    @IBOutlet weak var lblRequestInTime: UILabel!
    @IBOutlet weak var lblRequestOutTime: UILabel!
    @IBOutlet weak var personImageView: UIImageView!
    @IBOutlet weak var lblAttendanceType: UILabel!

    @IBOutlet weak var lblAwaitingApproval: UILabel!
    @IBOutlet weak var btnApprove: UIButton!
    @IBOutlet weak var btnReject: UIButton!
    @IBOutlet weak var btnViewDetails: UIButton!

    var onApproveTapped: (() -> Void)?
    var onRejectTapped: (() -> Void)?
    var onViewDetailsTapped: (() -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()
        setupStyling()
        setupActions()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        lblReguStatus?.setCornerRadius((lblReguStatus?.bounds.height ?? 25) / 2)
        btnApprove?.setCornerRadius((btnApprove?.bounds.height ?? 35) / 2)
        btnReject?.setCornerRadius((btnReject?.bounds.height ?? 35) / 2)
        if let personImageView = personImageView {
            let radius = min(personImageView.bounds.width, personImageView.bounds.height) / 2
            personImageView.setCornerRadius(radius > 0 ? radius : 20)
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        personImageView?.cancelImageLoad()
        personImageView?.image = nil
        onApproveTapped = nil
        onRejectTapped = nil
        onViewDetailsTapped = nil
    }

    private func setupStyling() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        approveView?.backgroundColor = AppColors.background
        approveView?.setCornerRadius(16)
        approveView?.setBorder(width: 1, color: AppColors.border)

        personImageView?.backgroundColor = AppColors.surfaceSecondary
        personImageView?.setBorder(width: 1, color: AppColors.border)
        personImageView?.clipsToBounds = true

        lblDesignation?.font = AppFonts.custom(.semiBold, size: 14)
        lblDesignation?.textColor = AppColors.textPrimary
        lblDesignation?.numberOfLines = 0

        lblAttendanceDate?.font = AppFonts.footnote
        lblAttendanceDate?.textColor = AppColors.textSecondary
        lblAttendanceDate?.numberOfLines = 1

        lblCheckIN?.font = AppFonts.cardTitle
        lblCheckIN?.textColor = AppColors.textPrimary
        lblCheckIN?.adjustsFontSizeToFitWidth = true
        lblCheckIN?.minimumScaleFactor = 0.72
        if let checkInLabel = lblCheckIN, let statusLabel = lblReguStatus {
            checkInLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            statusLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
            checkInLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusLabel.leadingAnchor, constant: -8).isActive = true
        }

        [lblRequestInTime, lblRequestOutTime].forEach { label in
            label?.font = AppFonts.custom(.medium, size: 13)
            label?.textColor = AppColors.textPrimary
            label?.adjustsFontSizeToFitWidth = true
            label?.minimumScaleFactor = 0.78
        }

        lblReasonForgot?.font = AppFonts.footnote
        lblReasonForgot?.textColor = AppColors.textSecondary
        lblReasonForgot?.numberOfLines = 0

        lblAwaitingApproval?.font = AppFonts.footnote
        lblAwaitingApproval?.textColor = AppColors.textSecondary
        lblAwaitingApproval?.numberOfLines = 0

        lblAttendanceType?.font = AppFonts.footnote
        lblAttendanceType?.textColor = AppColors.textSecondary
        lblAttendanceType?.numberOfLines = 1
    }

    private func setupActions() {
        btnApprove?.addTarget(self, action: #selector(handleApproveTap), for: .touchUpInside)
        btnReject?.addTarget(self, action: #selector(handleRejectTap), for: .touchUpInside)
    }

    func configure(with item: RegularizationRequestItem, showActionButtons: Bool) {
        lblDesignation?.text = item.headerDisplayText
        lblAttendanceDate?.text = item.attendanceDateText
        lblCheckIN?.text = item.existingTimeDisplayText
        lblRequestInTime?.text = item.requestedInTimeDisplayText
        lblRequestOutTime?.text = item.requestedOutTimeDisplayText
        lblReguStatus?.text = item.statusText
        lblReasonForgot?.text = item.reasonDisplayText
        lblAwaitingApproval?.text = item.awaitingText
        lblAttendanceType?.text = item.attendanceTypeDisplayText

        configurePersonImage(from: item.imageURL)
        applyStatusBadgeStyle(for: item.status)

        btnApprove?.isHidden = !showActionButtons
        btnReject?.isHidden = !showActionButtons
        btnApprove?.superview?.isHidden = !showActionButtons
    }

    private func configurePersonImage(from urlString: String?) {
        let placeholderImage = UIImage(systemName: "person.fill")
        if let trimmed = urlString?.trimmingCharacters(in: .whitespacesAndNewlines),
           !trimmed.isEmpty {
            personImageView?.contentMode = .scaleAspectFill
            personImageView?.tintColor = AppColors.textSecondary
            personImageView?.setImage(from: trimmed, placeholder: placeholderImage)
        } else {
            personImageView?.cancelImageLoad()
            personImageView?.contentMode = .center
            personImageView?.image = placeholderImage
            personImageView?.tintColor = AppColors.textSecondary
        }
    }

    private func applyStatusBadgeStyle(for status: RegularizationStatus) {
        switch status {
        case .pending:
            lblReguStatus?.backgroundColor = AppColors.amberBackground
            lblReguStatus?.textColor = AppColors.amberText
        case .approved:
            lblReguStatus?.backgroundColor = AppColors.approveBackground
            lblReguStatus?.textColor = AppColors.approvedGreen
        case .rejected:
            lblReguStatus?.backgroundColor = AppColors.highBackground
            lblReguStatus?.textColor = AppColors.highText
        }
    }

    @objc private func handleApproveTap() {
        onApproveTapped?()
    }

    @objc private func handleRejectTap() {
        onRejectTapped?()
    }
}
