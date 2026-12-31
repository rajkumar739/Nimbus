//
//  HistroyLeaveTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 29/12/26.
//

import UIKit

class HistroyLeaveTableViewCell: UITableViewCell {

    static let reuseIdentifier = "HistroyLeaveTableViewCell"
    private static let defaultCollectionHeight: CGFloat = 80

    @IBOutlet weak var lblLeaveType: UILabel!
    @IBOutlet weak var lblLeaveDate: UILabel!
    @IBOutlet weak var lblAppliedDate: UILabel!
    @IBOutlet weak var lblLeaveReason: UILabel!
    @IBOutlet weak var lblLeaveStatus: UILabel!
    @IBOutlet weak var lblAwaiting: UILabel!
    @IBOutlet weak var btnViewDetail: UIButton!
    @IBOutlet weak var btnAttachment: UIButton!
    @IBOutlet weak var btnCancel: UIButton!
    @IBOutlet weak var collectionView: UICollectionView!
    @IBOutlet weak var approveView: UIView!
    @IBOutlet weak var collectionViewHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var awaitingTopConstraint: NSLayoutConstraint!

    private var approvers: [LeaveApprovalStepItem] = []
    private var lastCollectionWidth: CGFloat = 0

    var onViewDetailsTapped: (() -> Void)?
    var onAttachmentTapped: (() -> Void)?
    var onCancelTapped: (() -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()
        setupStyling()
        setupCollectionView()
        setupActions()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        lblLeaveStatus?.setCornerRadius((lblLeaveStatus?.bounds.height ?? 26) / 2)
        [btnViewDetail, btnAttachment, btnCancel].forEach { button in
            button?.setCornerRadius((button?.bounds.height ?? 36) / 2)
        }
        if let collectionView = collectionView,
           abs(collectionView.bounds.width - lastCollectionWidth) > 0.5 {
            lastCollectionWidth = collectionView.bounds.width
            collectionView.collectionViewLayout.invalidateLayout()
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            approveView?.layer.borderColor = AppColors.border.cgColor
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        approvers = []
        lastCollectionWidth = 0
        collectionView?.reloadData()
        onViewDetailsTapped = nil
        onAttachmentTapped = nil
        onCancelTapped = nil
    }

    private func setupStyling() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        approveView?.backgroundColor = AppColors.background
        approveView?.setCornerRadius(16)
        approveView?.setBorder(width: 1, color: AppColors.border)

        lblLeaveType?.font = AppFonts.subheadline
        lblLeaveType?.textColor = AppColors.textSecondary

        lblLeaveDate?.font = AppFonts.custom(.bold, size: 16)
        lblLeaveDate?.textColor = AppColors.textPrimary
        lblLeaveDate?.adjustsFontSizeToFitWidth = true
        lblLeaveDate?.minimumScaleFactor = 0.78

        lblLeaveStatus?.font = AppFonts.custom(.semiBold, size: 13)
        lblLeaveStatus?.textAlignment = .center
        lblLeaveStatus?.clipsToBounds = true

        lblAppliedDate?.font = AppFonts.footnote
        lblAppliedDate?.textColor = AppColors.textSecondary
        lblAppliedDate?.numberOfLines = 0

        lblLeaveReason?.font = AppFonts.footnote
        lblLeaveReason?.textColor = AppColors.textSecondary
        lblLeaveReason?.numberOfLines = 0

        lblAwaiting?.font = AppFonts.footnote
        lblAwaiting?.textColor = AppColors.textSecondary
        lblAwaiting?.numberOfLines = 0

        styleActionButton(
            btnViewDetail,
            title: "View details",
            titleColor: AppColors.royalBlue,
            backgroundColor: AppColors.textBackground
        )
        styleActionButton(
            btnAttachment,
            title: "Attachment",
            titleColor: AppColors.royalBlue,
            backgroundColor: AppColors.textBackground
        )
        styleActionButton(
            btnCancel,
            title: "Cancel",
            titleColor: AppColors.highText,
            backgroundColor: AppColors.highBackground
        )
    }

    private func styleActionButton(
        _ button: UIButton?,
        title: String,
        titleColor: UIColor,
        backgroundColor: UIColor
    ) {
        guard let button = button else { return }
        button.setTitle(title, for: .normal)
        button.setTitleColor(titleColor, for: .normal)
        button.backgroundColor = backgroundColor
        button.titleLabel?.font = AppFonts.custom(.semiBold, size: 13)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.82
        button.titleLabel?.lineBreakMode = .byClipping
        button.clipsToBounds = true
    }

    private func setupCollectionView() {
        guard let collectionView = collectionView else { return }
        collectionView.backgroundColor = .clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.alwaysBounceHorizontal = false
        collectionView.delegate = self
        collectionView.dataSource = self

        if let flowLayout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            flowLayout.scrollDirection = .horizontal
            flowLayout.minimumLineSpacing = 0
            flowLayout.minimumInteritemSpacing = 0
            flowLayout.sectionInset = .zero
            flowLayout.estimatedItemSize = .zero
        }

        let nib = UINib(nibName: HistroyLeaveCollectionViewCell.reuseIdentifier, bundle: nil)
        collectionView.register(
            nib,
            forCellWithReuseIdentifier: HistroyLeaveCollectionViewCell.reuseIdentifier
        )
    }

    private func setupActions() {
        btnViewDetail?.addTarget(self, action: #selector(handleViewDetailsTap), for: .touchUpInside)
        btnAttachment?.addTarget(self, action: #selector(handleAttachmentTap), for: .touchUpInside)
        btnCancel?.addTarget(self, action: #selector(handleCancelTap), for: .touchUpInside)
    }

    func configure(with item: LeaveHistoryItem) {
        lblLeaveType?.text = item.leaveTypeDisplayText
        lblLeaveDate?.text = item.durationText
        lblAppliedDate?.text = item.appliedDisplayText
        lblLeaveReason?.text = item.reasonDisplayText
        lblAwaiting?.text = item.awaitingText

        lblLeaveStatus?.text = "  \(item.statusText)  "
        lblLeaveStatus?.textColor = item.status.textColor
        lblLeaveStatus?.backgroundColor = item.status.backgroundColor

        btnViewDetail?.isHidden = false
        btnAttachment?.isHidden = !item.hasAttachment
        btnCancel?.isHidden = !item.canCancel

        approvers = item.approvers
        if approvers.isEmpty {
            collectionView?.isHidden = true
            collectionViewHeightConstraint?.constant = 0
            awaitingTopConstraint?.constant = 2
        } else {
            collectionView?.isHidden = false
            collectionViewHeightConstraint?.constant = Self.defaultCollectionHeight
            awaitingTopConstraint?.constant = 8
        }

        collectionView?.reloadData()
        collectionView?.setContentOffset(.zero, animated: false)
    }

    @objc private func handleViewDetailsTap() {
        onViewDetailsTapped?()
    }

    @objc private func handleAttachmentTap() {
        onAttachmentTapped?()
    }

    @objc private func handleCancelTap() {
        onCancelTapped?()
    }
}

// MARK: - UICollectionViewDataSource & UICollectionViewDelegateFlowLayout

extension HistroyLeaveTableViewCell: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return approvers.count
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: HistroyLeaveCollectionViewCell.reuseIdentifier,
            for: indexPath
        ) as? HistroyLeaveCollectionViewCell else {
            return UICollectionViewCell()
        }

        let item = approvers[indexPath.item]
        let isLast = indexPath.item == approvers.count - 1
        cell.configure(with: item, isLast: isLast)
        return cell
    }

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        let height = collectionView.bounds.height > 0
            ? collectionView.bounds.height
            : Self.defaultCollectionHeight
        let lastItemWidth: CGFloat = 88
        let isLast = indexPath.item == approvers.count - 1
        if isLast {
            return CGSize(width: lastItemWidth, height: height)
        }

        let availableWidth = collectionView.bounds.width
        if approvers.count <= 3 && availableWidth > lastItemWidth {
            let remaining = availableWidth - lastItemWidth
            let calculated = floor(remaining / CGFloat(max(approvers.count - 1, 1)))
            let width = min(144, max(112, calculated))
            return CGSize(width: width, height: height)
        }

        return CGSize(width: 126, height: height)
    }
}
