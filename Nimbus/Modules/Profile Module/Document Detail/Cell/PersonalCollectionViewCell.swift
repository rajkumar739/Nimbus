//
//  PersonalCollectionViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import UIKit

public struct PersonalAuthorizationItem {
    public let title: String
    public let symbolName: String
    public let showsInfo: Bool
    public let infoMessage: String?
    public let imageURL: String?

    public init(
        title: String,
        symbolName: String,
        showsInfo: Bool,
        infoMessage: String?,
        imageURL: String?
    ) {
        self.title = title
        self.symbolName = symbolName
        self.showsInfo = showsInfo
        self.infoMessage = infoMessage
        self.imageURL = imageURL
    }
}

class PersonalCollectionViewCell: UICollectionViewCell {

    static let reuseIdentifier = "PersonalCollectionViewCell"

    // MARK: - Outlets

    @IBOutlet weak var viewPersonal: UIView!
    @IBOutlet weak var lblDocumentNam: UILabel!
    @IBOutlet weak var personImageView: UIImageView!

    // MARK: - Callbacks

    var onInfoTapped: (() -> Void)?

    // MARK: - UI Elements

    private let infoButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .regular)
        button.setImage(UIImage(systemName: "info.circle", withConfiguration: config), for: .normal)
        button.tintColor = AppColors.warning
        button.translatesAutoresizingMaskIntoConstraints = false
        button.isHidden = true
        return button
    }()

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        personImageView.setCornerRadius(personImageView.bounds.height / 2)
        if !viewPersonal.bounds.isEmpty {
            viewPersonal.layer.shadowPath = UIBezierPath(
                roundedRect: viewPersonal.bounds,
                cornerRadius: 14
            ).cgPath
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        personImageView.cancelImageLoad()
        onInfoTapped = nil
        infoButton.isHidden = true
    }

    // MARK: - Setup

    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        clipsToBounds = false
        contentView.clipsToBounds = false

        viewPersonal.backgroundColor = AppColors.background
        viewPersonal.layer.cornerRadius = 14
        viewPersonal.setBorder(width: 1, color: AppColors.border)
        viewPersonal.addShadow(
            color: .black,
            opacity: 0.05,
            offset: CGSize(width: 0, height: 2),
            radius: 6
        )

        personImageView.backgroundColor = AppColors.surfaceSecondary
        personImageView.tintColor = AppColors.textSecondary
        personImageView.contentMode = .scaleAspectFill
        personImageView.clipsToBounds = true
        personImageView.setBorder(width: 1, color: AppColors.border)

        lblDocumentNam.font = AppFonts.custom(.semiBold, size: 15)
        lblDocumentNam.textColor = AppColors.textPrimary
        lblDocumentNam.textAlignment = .center
        lblDocumentNam.adjustsFontSizeToFitWidth = true
        lblDocumentNam.minimumScaleFactor = 0.85

        infoButton.addTarget(self, action: #selector(handleInfoTap), for: .touchUpInside)
        viewPersonal.addSubview(infoButton)
        NSLayoutConstraint.activate([
            lblDocumentNam.leadingAnchor.constraint(greaterThanOrEqualTo: viewPersonal.leadingAnchor, constant: 8),
            lblDocumentNam.trailingAnchor.constraint(lessThanOrEqualTo: viewPersonal.trailingAnchor, constant: -8),
            infoButton.topAnchor.constraint(equalTo: viewPersonal.topAnchor, constant: 8),
            infoButton.trailingAnchor.constraint(equalTo: viewPersonal.trailingAnchor, constant: -8),
            infoButton.widthAnchor.constraint(equalToConstant: 24),
            infoButton.heightAnchor.constraint(equalToConstant: 24)
        ])
    }

    // MARK: - Configuration

    func configure(with item: PersonalAuthorizationItem) {
        lblDocumentNam.text = item.title
        infoButton.isHidden = !item.showsInfo

        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 34, weight: .regular)
        let placeholder = UIImage(systemName: item.symbolName, withConfiguration: symbolConfig)

        if let urlString = item.imageURL, !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            personImageView.contentMode = .scaleAspectFill
            personImageView.setImage(from: urlString, placeholder: placeholder)
        } else {
            personImageView.contentMode = .center
            personImageView.image = placeholder
        }
    }

    // MARK: - Actions

    @objc private func handleInfoTap() {
        onInfoTapped?()
    }
}
