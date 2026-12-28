//
//  CommonRecordBottomSheetController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import UIKit

// MARK: - Sheet Content Models

public struct CommonRecordProfileHeader: Equatable {
    public let image: UIImage?
    public let imageURL: String?
    public let fallbackImage: UIImage?
    public let lines: [String]

    public init(
        image: UIImage? = nil,
        imageURL: String? = nil,
        fallbackImage: UIImage? = nil,
        lines: [String]
    ) {
        self.image = image
        self.imageURL = imageURL
        self.fallbackImage = fallbackImage
        self.lines = lines
    }
}

public struct CommonRecordFieldItem: Equatable {
    public let title: String
    public let value: String

    public init(title: String, value: String) {
        self.title = title
        self.value = value
    }
}

public struct CommonRecordSheetContent: Equatable {
    public let title: String
    public let profileHeader: CommonRecordProfileHeader?
    public let fields: [CommonRecordFieldItem]

    public init(
        title: String,
        profileHeader: CommonRecordProfileHeader? = nil,
        fields: [CommonRecordFieldItem]
    ) {
        self.title = title
        self.profileHeader = profileHeader
        self.fields = fields
    }
}

// MARK: - CommonRecordBottomSheetController

public final class CommonRecordBottomSheetController: UIViewController {

    // MARK: - Constants

    private enum Constants {
        static let sheetCornerRadius: CGFloat = 22
        static let avatarSize: CGFloat = 64
        static let horizontalInset: CGFloat = 20
        static let initialOffsetY: CGFloat = 420
    }

    // MARK: - Properties

    private let content: CommonRecordSheetContent

    private let dimView = UIView()
    private let sheetView = UIView()
    private let titleLabel = UILabel()
    private let closeButton = UIButton(type: .system)
    private let dividerView = UIView()
    private let scrollView = UIScrollView()
    private let bodyStackView = UIStackView()
    private var avatarImageView: UIImageView?
    private var scrollHeightConstraint: NSLayoutConstraint?

    // MARK: - Initialization

    public init(content: CommonRecordSheetContent) {
        self.content = content
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        avatarImageView?.cancelImageLoad()
    }

    // MARK: - Presentation Helper

    public static func present(
        from presenter: UIViewController,
        content: CommonRecordSheetContent
    ) {
        let sheet = CommonRecordBottomSheetController(content: content)
        presenter.present(sheet, animated: false)
    }

    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        populateContent()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        sheetView.transform = CGAffineTransform(translationX: 0, y: Constants.initialOffsetY)
        dimView.alpha = 0
        UIView.animate(
            withDuration: 0.28,
            delay: 0,
            usingSpringWithDamping: 0.9,
            initialSpringVelocity: 0.4,
            options: .curveEaseOut
        ) {
            self.sheetView.transform = .identity
            self.dimView.alpha = 1
        }
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateScrollViewHeight()
    }

    // MARK: - Setup

    private func setupViews() {
        view.backgroundColor = .clear

        dimView.backgroundColor = UIColor.black.withAlphaComponent(0.42)
        dimView.translatesAutoresizingMaskIntoConstraints = false
        dimView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handleCloseTap)))
        view.addSubview(dimView)

        sheetView.backgroundColor = AppColors.background
        sheetView.layer.cornerRadius = Constants.sheetCornerRadius
        sheetView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        sheetView.clipsToBounds = true
        sheetView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sheetView)

        titleLabel.font = AppFonts.custom(.semiBold, size: 19)
        titleLabel.textColor = AppColors.textPrimary
        titleLabel.numberOfLines = 1
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.85
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let closeConfig = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: closeConfig), for: .normal)
        closeButton.tintColor = AppColors.textSecondary
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(handleCloseTap), for: .touchUpInside)

        dividerView.backgroundColor = AppColors.separator
        dividerView.translatesAutoresizingMaskIntoConstraints = false

        scrollView.showsVerticalScrollIndicator = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.alwaysBounceVertical = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        bodyStackView.axis = .vertical
        bodyStackView.spacing = 18
        bodyStackView.translatesAutoresizingMaskIntoConstraints = false

        sheetView.addSubview(titleLabel)
        sheetView.addSubview(closeButton)
        sheetView.addSubview(dividerView)
        sheetView.addSubview(scrollView)
        scrollView.addSubview(bodyStackView)

        let heightConstraint = scrollView.heightAnchor.constraint(equalToConstant: 120)
        heightConstraint.priority = .defaultHigh
        scrollHeightConstraint = heightConstraint

        NSLayoutConstraint.activate([
            dimView.topAnchor.constraint(equalTo: view.topAnchor),
            dimView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dimView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dimView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            sheetView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sheetView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sheetView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            sheetView.heightAnchor.constraint(lessThanOrEqualTo: view.heightAnchor, multiplier: 0.78),

            titleLabel.topAnchor.constraint(equalTo: sheetView.topAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor, constant: Constants.horizontalInset),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: closeButton.leadingAnchor, constant: -12),

            closeButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            closeButton.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor, constant: -14),
            closeButton.widthAnchor.constraint(equalToConstant: 34),
            closeButton.heightAnchor.constraint(equalToConstant: 34),

            dividerView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 14),
            dividerView.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor),
            dividerView.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor),
            dividerView.heightAnchor.constraint(equalToConstant: 1),

            scrollView.topAnchor.constraint(equalTo: dividerView.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: sheetView.safeAreaLayoutGuide.bottomAnchor),
            heightConstraint,

            bodyStackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 18),
            bodyStackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: Constants.horizontalInset),
            bodyStackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -Constants.horizontalInset),
            bodyStackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            bodyStackView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -(Constants.horizontalInset * 2))
        ])
    }

    private func populateContent() {
        titleLabel.text = content.title

        if let profileHeader = content.profileHeader {
            let headerView = makeProfileHeaderView(profileHeader)
            bodyStackView.addArrangedSubview(headerView)
        }

        for field in content.fields {
            let fieldView = makeFieldView(field)
            bodyStackView.addArrangedSubview(fieldView)
        }
    }

    private func makeProfileHeaderView(_ header: CommonRecordProfileHeader) -> UIView {
        let container = UIView()

        let avatar = UIImageView()
        avatar.contentMode = .scaleAspectFill
        avatar.clipsToBounds = true
        avatar.backgroundColor = AppColors.surfaceSecondary
        avatar.layer.cornerRadius = Constants.avatarSize / 2
        avatar.setBorder(width: 1, color: AppColors.border)
        avatar.translatesAutoresizingMaskIntoConstraints = false
        self.avatarImageView = avatar

        if let image = header.image {
            avatar.image = image
        } else if let urlString = header.imageURL,
                  !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            avatar.setImage(from: urlString, placeholder: header.fallbackImage)
        } else {
            avatar.image = header.fallbackImage
        }

        let linesStack = UIStackView()
        linesStack.axis = .vertical
        linesStack.spacing = 4
        linesStack.translatesAutoresizingMaskIntoConstraints = false

        let visibleLines = header.lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        for line in visibleLines {
            let label = UILabel()
            label.text = line
            label.font = AppFonts.custom(.semiBold, size: 15.5)
            label.textColor = AppColors.textPrimary
            label.numberOfLines = 0
            linesStack.addArrangedSubview(label)
        }

        container.addSubview(avatar)
        container.addSubview(linesStack)

        NSLayoutConstraint.activate([
            avatar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            avatar.topAnchor.constraint(greaterThanOrEqualTo: container.topAnchor),
            avatar.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor),
            avatar.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            avatar.widthAnchor.constraint(equalToConstant: Constants.avatarSize),
            avatar.heightAnchor.constraint(equalToConstant: Constants.avatarSize),

            linesStack.leadingAnchor.constraint(equalTo: avatar.trailingAnchor, constant: 16),
            linesStack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            linesStack.topAnchor.constraint(greaterThanOrEqualTo: container.topAnchor),
            linesStack.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor),
            linesStack.centerYAnchor.constraint(equalTo: container.centerYAnchor),

            container.heightAnchor.constraint(greaterThanOrEqualToConstant: Constants.avatarSize)
        ])

        return container
    }

    private func makeFieldView(_ field: CommonRecordFieldItem) -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = field.title
        titleLabel.font = AppFonts.custom(.semiBold, size: 15)
        titleLabel.textColor = AppColors.textPrimary
        titleLabel.numberOfLines = 0

        let valueLabel = UILabel()
        valueLabel.text = field.value
        valueLabel.font = AppFonts.custom(.regular, size: 15)
        valueLabel.textColor = AppColors.textSecondary
        valueLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        stack.axis = .vertical
        stack.spacing = 4
        return stack
    }

    private func updateScrollViewHeight() {
        let availableWidth = max(scrollView.bounds.width, view.bounds.width)
        guard availableWidth > 0 else { return }

        let targetSize = CGSize(
            width: availableWidth - (Constants.horizontalInset * 2),
            height: UIView.layoutFittingCompressedSize.height
        )
        let bodyHeight = bodyStackView.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        let contentHeight = bodyHeight + 18 + 24
        if abs((scrollHeightConstraint?.constant ?? 0) - contentHeight) > 0.5 {
            scrollHeightConstraint?.constant = contentHeight
        }
    }

    // MARK: - Actions

    @objc private func handleCloseTap() {
        UIView.animate(withDuration: 0.2, animations: {
            self.sheetView.transform = CGAffineTransform(translationX: 0, y: max(self.sheetView.bounds.height, Constants.initialOffsetY))
            self.dimView.alpha = 0
        }, completion: { _ in
            self.dismiss(animated: false)
        })
    }
}
