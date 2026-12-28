//
//  MyRequestTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import UIKit

class MyRequestTableViewCell: UITableViewCell {

    static let reuseIdentifier = "MyRequestTableViewCell"

    @IBOutlet weak var approveReqView: UIView!
    @IBOutlet weak var lblReqDesignation: UILabel!
    @IBOutlet weak var lblReqCheckIN: UILabel!
    @IBOutlet weak var lblReguStatus: UILabel!
    @IBOutlet weak var lblReqRequestedTime: UILabel!
    @IBOutlet weak var lblReasonForgot: UILabel!

    @IBOutlet weak var collectionView: UICollectionView!

    @IBOutlet weak var lblReqAwaitingApproval: UILabel!
    @IBOutlet weak var btnReqViewDetails: UIButton!

    private var levelItems: [LevelStepDisplayItem] = []

    var onViewDetailsTapped: (() -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()
        setupStyling()
        setupCollectionView()
        setupActions()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        lblReguStatus?.setCornerRadius((lblReguStatus?.bounds.height ?? 25) / 2)
        btnReqViewDetails?.setCornerRadius((btnReqViewDetails?.bounds.height ?? 35) / 2)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        levelItems = []
        collectionView?.reloadData()
        onViewDetailsTapped = nil
    }

    private func setupStyling() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        approveReqView?.backgroundColor = AppColors.background
        approveReqView?.setCornerRadius(16)
        approveReqView?.setBorder(width: 1, color: AppColors.border)

        lblReqDesignation?.font = AppFonts.subheadline.withSize(13)
        lblReqDesignation?.textColor = AppColors.textSecondary
        lblReqCheckIN?.textColor = AppColors.textPrimary
        lblReqCheckIN?.adjustsFontSizeToFitWidth = true
        lblReqCheckIN?.minimumScaleFactor = 0.72
        if let checkInLabel = lblReqCheckIN, let statusLabel = lblReguStatus {
            checkInLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            statusLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
            checkInLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusLabel.leadingAnchor, constant: -8).isActive = true
        }
    }

    private func setupCollectionView() {
        guard let collectionView = collectionView else { return }
        collectionView.backgroundColor = .clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.alwaysBounceHorizontal = true
        collectionView.delegate = self
        collectionView.dataSource = self

        if let flowLayout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            flowLayout.scrollDirection = .horizontal
            flowLayout.minimumLineSpacing = 0
            flowLayout.minimumInteritemSpacing = 0
            flowLayout.sectionInset = .zero
        }

        let nib = UINib(nibName: LevelCollectionViewCell.reuseIdentifier, bundle: nil)
        collectionView.register(nib, forCellWithReuseIdentifier: LevelCollectionViewCell.reuseIdentifier)
    }

    private func setupActions() {
        btnReqViewDetails?.addTarget(self, action: #selector(handleViewDetailsTap), for: .touchUpInside)
    }

    func configure(with item: MyRequestItem) {
        lblReqDesignation?.text = item.requesterTitle
        lblReqCheckIN?.text = item.loggedTimeText
        lblReguStatus?.text = item.statusText
        lblReqRequestedTime?.text = item.requestedDisplayText
        lblReasonForgot?.text = item.reasonDisplayText
        lblReqAwaitingApproval?.text = item.awaitingText

        applyStatusBadgeStyle(for: item.status)
        levelItems = Self.buildLevelItems(from: item)
        collectionView?.reloadData()
        collectionView?.setContentOffset(.zero, animated: false)
    }

    private static func buildLevelItems(from item: MyRequestItem) -> [LevelStepDisplayItem] {
        if !item.approvals.isEmpty {
            let sortedApprovals = item.approvals.sorted { ($0.levelNo ?? 0) < ($1.levelNo ?? 0) }
            return sortedApprovals.enumerated().map { index, approval in
                let approverName = approval.approverName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let designation = approval.designation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let levelNumber = approval.levelNo ?? (index + 1)

                let title: String
                if !approverName.isEmpty {
                    title = approverName
                } else if !designation.isEmpty {
                    title = designation
                } else {
                    title = "Level \(levelNumber)"
                }

                return LevelStepDisplayItem(
                    title: title,
                    imageURL: approval.approverImage,
                    state: mapApprovalStepState(approval.approvalStatus)
                )
            }
        }

        return [
            LevelStepDisplayItem(title: "Lead", imageURL: nil, state: item.leadStep),
            LevelStepDisplayItem(title: "Mgr", imageURL: nil, state: item.managerStep),
            LevelStepDisplayItem(title: "HR", imageURL: nil, state: item.hrStep),
            LevelStepDisplayItem(title: "CEO", imageURL: nil, state: item.ceoStep)
        ]
    }

    private static func mapApprovalStepState(_ rawStatus: String?) -> ApprovalStepState {
        switch rawStatus?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? "" {
        case "approved", "completed":
            return .completed
        case "pending", "current", "inprogress", "in progress":
            return .current
        case "rejected", "declined":
            return .rejected
        default:
            return .upcoming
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

    @objc private func handleViewDetailsTap() {
        onViewDetailsTapped?()
    }
}

// MARK: - UICollectionViewDataSource & UICollectionViewDelegateFlowLayout

extension MyRequestTableViewCell: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return levelItems.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: LevelCollectionViewCell.reuseIdentifier,
            for: indexPath
        ) as? LevelCollectionViewCell else {
            return UICollectionViewCell()
        }

        let item = levelItems[indexPath.item]
        let isLast = indexPath.item == levelItems.count - 1
        cell.configure(with: item, isLast: isLast)
        return cell
    }

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        let height = collectionView.bounds.height > 0 ? collectionView.bounds.height : 92
        let isLast = indexPath.item == levelItems.count - 1
        return CGSize(width: isLast ? 92 : 144, height: height)
    }
}
