//
//  LeaveHistoryDetailController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 29/12/26.
//

import UIKit

final class LeaveHistoryDetailController: UIViewController {

    private let item: LeaveHistoryItem

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    init(item: LeaveHistoryItem) {
        self.item = item
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppColors.background

        let navBar = CommonNavigationBar.attach(to: self,title: "Leave details",titleAlignment: .left,leftSystemIcon: "chevron.left")

        setupLayout(below: navBar)
        populateContent()
    }

    private func setupLayout(below navBar: CommonNavigationBar) {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        view.addSubview(scrollView)

        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 24, right: 16)
        contentStack.isLayoutMarginsRelativeArrangement = true
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: navBar.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])
    }

    private func populateContent() {
        contentStack.addArrangedSubview(makeSummaryCard())

        let sectionLabel = UILabel()
        sectionLabel.text = "Approval chain"
        sectionLabel.font = AppFonts.sectionHeader
        sectionLabel.textColor = AppColors.textPrimary
        contentStack.addArrangedSubview(sectionLabel)

        contentStack.addArrangedSubview(makeApprovalChainCard())
    }

    private func makeSummaryCard() -> UIView {
        let card = UIView()
        card.backgroundColor = AppColors.background
        card.setCornerRadius(16)
        card.setBorder(width: 1, color: AppColors.border)

        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 8
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16)
        ])

        let headerLabel = UILabel()
        headerLabel.text = item.leaveTypeDisplayText
        headerLabel.font = AppFonts.subheadline
        headerLabel.textColor = AppColors.textSecondary
        headerLabel.numberOfLines = 0
        stack.addArrangedSubview(headerLabel)

        let durationLabel = UILabel()
        durationLabel.text = item.durationText
        durationLabel.font = AppFonts.custom(.bold, size: 17)
        durationLabel.textColor = AppColors.textPrimary
        durationLabel.numberOfLines = 0
        stack.addArrangedSubview(durationLabel)

        stack.addArrangedSubview(makeMetadataLabel(title: "Leaves date", value: item.requestedDatesText))
        stack.addArrangedSubview(makeMetadataLabel(title: "Holiday date", value: item.holidayDatesText))
        stack.addArrangedSubview(makeMetadataLabel(title: "Weekly Off date", value: item.weekOffDatesText))
        stack.addArrangedSubview(makeMetadataLabel(title: "Approved date", value: item.approvedDatesText))
        stack.addArrangedSubview(makeMetadataLabel(title: "Rejected date", value: item.rejectedDatesText))
        stack.addArrangedSubview(makeMetadataLabel(title: "Requested Leave days", value: item.requestedLeaveDaysText))
        stack.addArrangedSubview(makeMetadataLabel(title: "Approved Leave days", value: item.approvedLeaveDaysText))

        return card
    }

    private func makeApprovalChainCard() -> UIView {
        let card = UIView()
        card.backgroundColor = AppColors.background
        card.setCornerRadius(16)
        card.setBorder(width: 1, color: AppColors.border)

        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 0
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16)
        ])

        if item.approvers.isEmpty {
            let emptyLabel = UILabel()
            emptyLabel.text = "No approval steps available."
            emptyLabel.font = AppFonts.footnote
            emptyLabel.textColor = AppColors.textSecondary
            stack.addArrangedSubview(emptyLabel)
            return card
        }

        for (index, step) in item.approvers.enumerated() {
            let isLast = index == item.approvers.count - 1
            stack.addArrangedSubview(makeStepRow(step: step, isLast: isLast))
        }

        return card
    }

    private func makeStepRow(step: LeaveApprovalStepItem, isLast: Bool) -> UIView {
        let row = UIView()

        let avatarContainer = UIView()
        avatarContainer.translatesAutoresizingMaskIntoConstraints = false

        let avatarView = UIImageView()
        avatarView.translatesAutoresizingMaskIntoConstraints = false
        avatarView.clipsToBounds = true
        avatarView.setCornerRadius(20)
        avatarView.backgroundColor = AppColors.surfaceSecondary
        avatarView.layer.borderWidth = 2

        let badgeView = UIImageView()
        badgeView.translatesAutoresizingMaskIntoConstraints = false
        badgeView.clipsToBounds = true
        badgeView.setCornerRadius(8)
        badgeView.contentMode = .scaleAspectFit
        badgeView.backgroundColor = AppColors.background

        let connectorLine = UIView()
        connectorLine.translatesAutoresizingMaskIntoConstraints = false
        connectorLine.isHidden = isLast

        avatarContainer.addSubviews(avatarView, badgeView, connectorLine)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = step.title
        titleLabel.font = AppFonts.custom(.semiBold, size: 14)
        titleLabel.textColor = AppColors.textPrimary
        titleLabel.numberOfLines = 0

        let subtitleLabel = UILabel()
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.text = step.defaultSubtitle
        subtitleLabel.font = AppFonts.footnote
        subtitleLabel.textColor = AppColors.textSecondary
        subtitleLabel.numberOfLines = 0

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.axis = .vertical
        textStack.spacing = 2

        row.addSubviews(avatarContainer, textStack)

        NSLayoutConstraint.activate([
            avatarContainer.topAnchor.constraint(equalTo: row.topAnchor),
            avatarContainer.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            avatarContainer.bottomAnchor.constraint(equalTo: row.bottomAnchor),
            avatarContainer.widthAnchor.constraint(equalToConstant: 44),

            avatarView.topAnchor.constraint(equalTo: avatarContainer.topAnchor, constant: 2),
            avatarView.centerXAnchor.constraint(equalTo: avatarContainer.centerXAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: 40),
            avatarView.heightAnchor.constraint(equalToConstant: 40),

            badgeView.topAnchor.constraint(equalTo: avatarView.topAnchor, constant: -2),
            badgeView.trailingAnchor.constraint(equalTo: avatarView.trailingAnchor, constant: 2),
            badgeView.widthAnchor.constraint(equalToConstant: 16),
            badgeView.heightAnchor.constraint(equalToConstant: 16),

            connectorLine.topAnchor.constraint(equalTo: avatarView.bottomAnchor, constant: 4),
            connectorLine.centerXAnchor.constraint(equalTo: avatarView.centerXAnchor),
            connectorLine.widthAnchor.constraint(equalToConstant: 2),
            connectorLine.bottomAnchor.constraint(equalTo: avatarContainer.bottomAnchor, constant: -2),
            connectorLine.heightAnchor.constraint(greaterThanOrEqualToConstant: isLast ? 0 : 20),

            textStack.topAnchor.constraint(equalTo: avatarView.topAnchor, constant: 2),
            textStack.leadingAnchor.constraint(equalTo: avatarContainer.trailingAnchor, constant: 12),
            textStack.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            textStack.bottomAnchor.constraint(lessThanOrEqualTo: row.bottomAnchor, constant: -14)
        ])

        configureStepVisuals(step: step, avatarView: avatarView, badgeView: badgeView, connectorLine: connectorLine)
        return row
    }

    private func configureStepVisuals(
        step: LeaveApprovalStepItem,
        avatarView: UIImageView,
        badgeView: UIImageView,
        connectorLine: UIView
    ) {
        LeaveApproverVisualHelper.configureAvatarImageView(avatarView, from: step.imageURL)
        avatarView.layer.borderColor = LeaveApproverVisualHelper.borderColor(for: step.state).cgColor
        LeaveApproverVisualHelper.applyBadgeAndLine(
            for: step.state,
            badgeView: badgeView,
            connectorView: connectorLine
        )
    }

    private func makeMetadataLabel(title: String, value: String?) -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        let trimmedValue = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayValue = (trimmedValue?.isEmpty == false) ? trimmedValue! : "--"

        let attributed = NSMutableAttributedString(
            string: "\(title): ",
            attributes: [
                .font: AppFonts.footnote,
                .foregroundColor: AppColors.textSecondary
            ]
        )
        attributed.append(
            NSAttributedString(
                string: displayValue,
                attributes: [
                    .font: AppFonts.custom(.medium, size: 13),
                    .foregroundColor: AppColors.textPrimary
                ]
            )
        )
        label.attributedText = attributed
        return label
    }
}
