//
//  AttachmentTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import UIKit

public struct DocumentAttachmentItem {
    public let title: String
    public let proofNumber: String
    public let imageURL: String?

    public init(
        title: String,
        proofNumber: String,
        imageURL: String?
    ) {
        self.title = title
        self.proofNumber = proofNumber
        self.imageURL = imageURL
    }
}

class AttachmentTableViewCell: UITableViewCell {

    static let reuseIdentifier = "AttachmentTableViewCell"

    // MARK: - Outlets

    @IBOutlet weak var viewEducation: UIView!
    @IBOutlet weak var btnView: UIButton!
    @IBOutlet weak var lblPanCard: UILabel!
    @IBOutlet weak var lblDocumentNam: UILabel!

    // MARK: - Callbacks

    var onViewTapped: (() -> Void)?

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if !viewEducation.bounds.isEmpty {
            viewEducation.layer.shadowPath = UIBezierPath(
                roundedRect: viewEducation.bounds,
                cornerRadius: 14
            ).cgPath
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        onViewTapped = nil
    }

    // MARK: - Setup

    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        clipsToBounds = false
        contentView.clipsToBounds = false

        viewEducation.backgroundColor = AppColors.background
        viewEducation.layer.cornerRadius = 14
        viewEducation.setBorder(width: 1, color: AppColors.border)
        viewEducation.addShadow(
            color: .black,
            opacity: 0.04,
            offset: CGSize(width: 0, height: 2),
            radius: 6
        )

        lblDocumentNam.font = AppFonts.custom(.bold, size: 15)
        lblDocumentNam.textColor = AppColors.royalBlue
        lblDocumentNam.numberOfLines = 2

        lblPanCard.font = AppFonts.custom(.regular, size: 14)
        lblPanCard.textColor = AppColors.textSecondary
        lblPanCard.numberOfLines = 1

        btnView.backgroundColor = AppColors.royalBlue
        btnView.setTitleColor(.white, for: .normal)
        btnView.titleLabel?.font = AppFonts.custom(.semiBold, size: 14)
        btnView.setCornerRadius(8)
        btnView.addTarget(self, action: #selector(handleViewTap), for: .touchUpInside)
    }

    // MARK: - Configuration

    func configure(with item: DocumentAttachmentItem) {
        lblDocumentNam.text = item.title.uppercased()
        lblPanCard.text = item.proofNumber
        let hasURL = !(item.imageURL?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        btnView.alpha = hasURL ? 1.0 : 0.5
    }

    // MARK: - Actions

    @objc private func handleViewTap() {
        onViewTapped?()
    }
}
