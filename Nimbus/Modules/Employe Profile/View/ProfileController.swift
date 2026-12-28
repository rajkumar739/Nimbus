//
//  ProfileController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 02/12/26.
//

import UIKit

class ProfileController: UIViewController {

    // MARK: - Constants

    private enum Constants {
        static let cardCornerRadius: CGFloat = 16
        static let profileCardCornerRadius: CGFloat = 18
        static let tableEstimatedRowHeight: CGFloat = 120
    }

    // MARK: - Outlets

    @IBOutlet weak var viewProfile: UIView!
    @IBOutlet weak var profileImage: UIImageView!
    @IBOutlet weak var lblDesignation: UILabel!
    @IBOutlet weak var lblOnProbation: UILabel!
    @IBOutlet weak var lblName: UILabel!
    @IBOutlet weak var btnCamera: UIButton!
    @IBOutlet weak var cameraIcon: UIImageView!
    @IBOutlet weak var viewPicture: UIView!
    @IBOutlet weak var collectionView: UICollectionView!
    @IBOutlet weak var tblDocumentView: UITableView!

    // MARK: - Properties

    private let viewModel: ProfileViewModelProtocol = ProfileViewModel()
    private var documentTableHeightConstraint: NSLayoutConstraint?
    private var lastCollectionViewSize: CGSize = .zero
    private var selectedProfileImage: UIImage?
    private var loadedProfilePhotoURL: String?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupCollectionView()
        setupTableView()
        bindViewModel()
        viewModel.loadProfile()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        profileImage.setCornerRadius(profileImage.bounds.height / 2)
        lblOnProbation.setCornerRadius(lblOnProbation.bounds.height / 2)
        btnCamera.setCornerRadius(btnCamera.bounds.height / 2)

        if !viewPicture.bounds.isEmpty {
            viewPicture.layer.shadowPath = UIBezierPath(
                roundedRect: viewPicture.bounds,
                cornerRadius: Constants.cardCornerRadius
            ).cgPath
        }

        if collectionView.bounds.size != lastCollectionViewSize {
            lastCollectionViewSize = collectionView.bounds.size
            collectionView.collectionViewLayout.invalidateLayout()
        }

        updateDocumentTableHeight()
    }

    // MARK: - UI Setup

    private func setupUI() {
        view.backgroundColor = AppColors.background
        viewProfile.setCornerRadius(Constants.profileCardCornerRadius)

        viewPicture.backgroundColor = AppColors.background
        viewPicture.layer.cornerRadius = Constants.cardCornerRadius
        viewPicture.addShadow(
            color: .black,
            opacity: 0.07,
            offset: CGSize(width: 0, height: 2),
            radius: 7
        )

        profileImage.contentMode = .scaleAspectFill
        profileImage.clipsToBounds = true
        profileImage.isUserInteractionEnabled = true
        let imageTapGesture = UITapGestureRecognizer(
            target: self,
            action: #selector(handleProfileImageTap)
        )
        profileImage.addGestureRecognizer(imageTapGesture)

        btnCamera.tintColor = AppColors.textOnPrimary
        btnCamera.addTarget(self, action: #selector(handleCameraTap), for: .touchUpInside)
    }

    private func setupCollectionView() {
        collectionView.backgroundColor = .clear
        collectionView.setCornerRadius(Constants.cardCornerRadius)
        collectionView.isScrollEnabled = false
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false

        if let flowLayout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            flowLayout.scrollDirection = .horizontal
            flowLayout.estimatedItemSize = .zero
            flowLayout.minimumLineSpacing = 0
            flowLayout.minimumInteritemSpacing = 0
            flowLayout.sectionInset = .zero
        }

        collectionView.delegate = self
        collectionView.dataSource = self
    }

    private func setupTableView() {
        let nib = UINib(nibName: ProfileDocumentTableViewCell.reuseIdentifier, bundle: nil)
        tblDocumentView.register(nib, forCellReuseIdentifier: ProfileDocumentTableViewCell.reuseIdentifier)
        tblDocumentView.delegate = self
        tblDocumentView.dataSource = self
        tblDocumentView.separatorStyle = .none
        tblDocumentView.backgroundColor = .clear
        tblDocumentView.isScrollEnabled = false
        tblDocumentView.rowHeight = UITableView.automaticDimension
        tblDocumentView.estimatedRowHeight = Constants.tableEstimatedRowHeight

        let heightConstraint = tblDocumentView.heightAnchor.constraint(equalToConstant: 0)
        heightConstraint.isActive = true
        documentTableHeightConstraint = heightConstraint
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                self.showLoadingHUD(message: "Loading profile...")
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.renderProfile()
            self?.collectionView.reloadData()
            self?.tblDocumentView.reloadData()
            self?.updateDocumentTableHeight()
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.presentAlert(title: title, message: message)
        }

        viewModel.onVerificationSheetReady = { [weak self] content in
            guard let self = self else { return }
            CommonRecordBottomSheetController.present(from: self, content: content)
        }
    }

    private func renderProfile() {
        guard let profile = viewModel.profile else { return }

        let fallbackImage = makeInitialsImage(
            initials: profile.initials,
            backgroundColor: AppColors.royalBlue
        )

        if let selectedProfileImage {
            profileImage.image = selectedProfileImage
        } else if let photoURL = profile.photoURL, !photoURL.isEmpty {
            if loadedProfilePhotoURL != photoURL {
                loadedProfilePhotoURL = photoURL
                profileImage.setImage(from: photoURL, placeholder: fallbackImage)
            }
        } else {
            loadedProfilePhotoURL = nil
            profileImage.cancelImageLoad()
            profileImage.image = fallbackImage
        }
        lblName.text = profile.fullName
        lblDesignation.text = profile.designationSubtitle
        lblOnProbation.text = profile.probationStatus
    }

    private func updateDocumentTableHeight() {
        tblDocumentView.layoutIfNeeded()
        documentTableHeightConstraint?.constant = tblDocumentView.contentSize.height
    }

    private func makeInitialsImage(initials: String, backgroundColor: UIColor) -> UIImage {
        let size = CGSize(width: 80, height: 80)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            backgroundColor.setFill()
            context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))

            let attributes: [NSAttributedString.Key: Any] = [
                .font: AppFonts.title2,
                .foregroundColor: AppColors.textOnPrimary
            ]
            let attributed = NSAttributedString(string: initials, attributes: attributes)
            let textSize = attributed.size()
            let textRect = CGRect(
                x: (size.width - textSize.width) / 2,
                y: (size.height - textSize.height) / 2,
                width: textSize.width,
                height: textSize.height
            )
            attributed.draw(in: textRect)
        }
    }

    private func presentAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func presentImagePreview(image: UIImage, title: String) {
        let previewVC = ImagePreviewViewController(image: image, titleText: title)
        present(previewVC, animated: true)
    }

    private func presentImageSourceOptions() {
        let sheet = ImageSourceSheetController(
            titleText: "Update Photo",
            subtitleText: "Choose an image source",
            onSelectSource: { [weak self] sourceType in
                self?.presentImagePicker(sourceType: sourceType)
            }
        )
        present(sheet, animated: true)
    }

    private func presentImagePicker(sourceType: UIImagePickerController.SourceType) {
        guard UIImagePickerController.isSourceTypeAvailable(sourceType) else {
            let sourceName = sourceType == .camera ? "Camera" : "Photo library"
            presentAlert(title: "\(sourceName) Unavailable", message: "\(sourceName) is not available on this device.")
            return
        }

        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = sourceType
        picker.allowsEditing = true
        present(picker, animated: true)
    }

    // MARK: - Actions

    @objc private func handleCameraTap() {
        presentImageSourceOptions()
    }

    @objc private func handleProfileImageTap() {
        guard let image = profileImage.image else { return }
        let title = lblName.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        let previewTitle = (title?.isEmpty == false) ? title! : "Profile Photo"
        presentImagePreview(image: image, title: previewTitle)
    }
}

// MARK: - UIImagePickerControllerDelegate & UINavigationControllerDelegate

extension ProfileController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        let pickedImage = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage)

        picker.dismiss(animated: true) { [weak self] in
            guard let self, let image = pickedImage else { return }
            self.selectedProfileImage = image
            self.loadedProfilePhotoURL = nil
            self.profileImage.cancelImageLoad()
            self.profileImage.image = image
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

// MARK: - ImagePreviewViewController

final class ImagePreviewViewController: UIViewController, UIScrollViewDelegate {

    private let previewImage: UIImage?
    private let imageURLString: String?
    private let titleText: String

    private let scrollView = UIScrollView()
    private let imageView = UIImageView()
    private let headerContainer = UIView()
    private let activityIndicator = UIActivityIndicatorView(style: .large)
    private let statusLabel = UILabel()
    private var imageTask: URLSessionDataTask?

    init(image: UIImage, titleText: String) {
        self.previewImage = image
        self.imageURLString = nil
        self.titleText = titleText
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    init(imageURLString: String, titleText: String) {
        self.previewImage = nil
        self.imageURLString = imageURLString
        self.titleText = titleText
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        imageTask?.cancel()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        setupGestures()
        loadImageIfNeeded()
    }

    private func setupViews() {
        view.backgroundColor = UIColor.black.withAlphaComponent(0.95)

        scrollView.delegate = self
        scrollView.minimumZoomScale = 1.0
        scrollView.maximumZoomScale = 4.0
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.bouncesZoom = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        imageView.image = previewImage
        imageView.contentMode = .scaleAspectFit
        imageView.isUserInteractionEnabled = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(imageView)

        activityIndicator.color = .white
        activityIndicator.hidesWhenStopped = true
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(activityIndicator)

        statusLabel.font = AppFonts.custom(.medium, size: 14)
        statusLabel.textColor = UIColor.white.withAlphaComponent(0.85)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.isHidden = true
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)

        headerContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerContainer)

        let titleLabel = UILabel()
        titleLabel.text = titleText
        titleLabel.font = AppFonts.custom(.semiBold, size: 17)
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 1
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.tintColor = .white
        closeButton.backgroundColor = UIColor.white.withAlphaComponent(0.16)
        closeButton.layer.cornerRadius = 18
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(handleCloseTap), for: .touchUpInside)

        headerContainer.addSubview(titleLabel)
        headerContainer.addSubview(closeButton)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            imageView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            imageView.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor),
            imageView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),

            activityIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor),

            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            statusLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),

            headerContainer.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            headerContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            headerContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            headerContainer.heightAnchor.constraint(equalToConstant: 44),

            closeButton.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor),
            closeButton.centerYAnchor.constraint(equalTo: headerContainer.centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 36),
            closeButton.heightAnchor.constraint(equalToConstant: 36),

            titleLabel.centerXAnchor.constraint(equalTo: headerContainer.centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: headerContainer.centerYAnchor),
            titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: headerContainer.leadingAnchor, constant: 44),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: closeButton.leadingAnchor, constant: -8)
        ])
    }

    private func loadImageIfNeeded() {
        guard previewImage == nil else { return }
        guard let urlString = imageURLString?.trimmingCharacters(in: .whitespacesAndNewlines),
              let url = URL(string: urlString),
              !urlString.isEmpty else {
            statusLabel.text = "Invalid document URL."
            statusLabel.isHidden = false
            return
        }

        activityIndicator.startAnimating()
        statusLabel.isHidden = true

        imageTask = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.activityIndicator.stopAnimating()

                if let httpResponse = response as? HTTPURLResponse,
                   !(200...299).contains(httpResponse.statusCode) {
                    self.statusLabel.text = "Unable to load document image."
                    self.statusLabel.isHidden = false
                    return
                }

                guard error == nil,
                      let data = data,
                      let loadedImage = UIImage(data: data) else {
                    self.statusLabel.text = "Unable to load document image."
                    self.statusLabel.isHidden = false
                    return
                }

                self.imageView.image = loadedImage
            }
        }
        imageTask?.resume()
    }

    private func setupGestures() {
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        scrollView.addGestureRecognizer(doubleTap)

        let singleTap = UITapGestureRecognizer(target: self, action: #selector(handleSingleTap))
        singleTap.numberOfTapsRequired = 1
        singleTap.require(toFail: doubleTap)
        scrollView.addGestureRecognizer(singleTap)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        return imageView
    }

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        if scrollView.zoomScale > scrollView.minimumZoomScale {
            scrollView.setZoomScale(scrollView.minimumZoomScale, animated: true)
        } else {
            let point = gesture.location(in: imageView)
            let zoomScale: CGFloat = 2.5
            let width = scrollView.bounds.width / zoomScale
            let height = scrollView.bounds.height / zoomScale
            let zoomRect = CGRect(
                x: point.x - width / 2,
                y: point.y - height / 2,
                width: width,
                height: height
            )
            scrollView.zoom(to: zoomRect, animated: true)
        }
    }

    @objc private func handleSingleTap() {
        if scrollView.zoomScale == scrollView.minimumZoomScale {
            dismiss(animated: true)
        }
    }

    @objc private func handleCloseTap() {
        dismiss(animated: true)
    }
}

// MARK: - ImageSourceSheetController

private final class ImageSourceSheetController: UIViewController {

    private let titleText: String
    private let subtitleText: String
    private let onSelectSource: (UIImagePickerController.SourceType) -> Void

    private let dimView = UIView()
    private let sheetView = UIView()

    init(
        titleText: String,
        subtitleText: String,
        onSelectSource: @escaping (UIImagePickerController.SourceType) -> Void
    ) {
        self.titleText = titleText
        self.subtitleText = subtitleText
        self.onSelectSource = onSelectSource
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        sheetView.transform = CGAffineTransform(translationX: 0, y: 320)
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

    private func setupViews() {
        view.backgroundColor = .clear

        dimView.backgroundColor = UIColor.black.withAlphaComponent(0.38)
        dimView.translatesAutoresizingMaskIntoConstraints = false
        dimView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handleCancel)))
        view.addSubview(dimView)

        sheetView.backgroundColor = AppColors.background
        sheetView.layer.cornerRadius = 24
        sheetView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        sheetView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sheetView)

        let grabber = UIView()
        grabber.backgroundColor = AppColors.border
        grabber.layer.cornerRadius = 2
        grabber.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()
        titleLabel.text = titleText
        titleLabel.font = AppFonts.custom(.semiBold, size: 18)
        titleLabel.textColor = AppColors.textPrimary
        titleLabel.textAlignment = .center

        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitleText
        subtitleLabel.font = AppFonts.custom(.regular, size: 13)
        subtitleLabel.textColor = AppColors.textSecondary
        subtitleLabel.textAlignment = .center

        let cameraOption = makeOptionRow(
            iconName: "camera.fill",
            title: "Camera",
            subtitle: "Take a new photo",
            action: #selector(handleCameraSelected)
        )

        let galleryOption = makeOptionRow(
            iconName: "photo.on.rectangle",
            title: "Gallery",
            subtitle: "Choose from photo library",
            action: #selector(handleGallerySelected)
        )

        let cancelButton = UIButton(type: .system)
        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.titleLabel?.font = AppFonts.custom(.semiBold, size: 15)
        cancelButton.setTitleColor(AppColors.textPrimary, for: .normal)
        cancelButton.backgroundColor = AppColors.cardSurface
        cancelButton.layer.cornerRadius = 14
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.heightAnchor.constraint(equalToConstant: 48).isActive = true
        cancelButton.addTarget(self, action: #selector(handleCancel), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [
            titleLabel,
            subtitleLabel,
            cameraOption,
            galleryOption,
            cancelButton
        ])
        stack.axis = .vertical
        stack.spacing = 10
        stack.setCustomSpacing(4, after: titleLabel)
        stack.setCustomSpacing(16, after: subtitleLabel)
        stack.setCustomSpacing(14, after: galleryOption)
        stack.translatesAutoresizingMaskIntoConstraints = false

        sheetView.addSubview(grabber)
        sheetView.addSubview(stack)

        NSLayoutConstraint.activate([
            dimView.topAnchor.constraint(equalTo: view.topAnchor),
            dimView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dimView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dimView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            sheetView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sheetView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sheetView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            grabber.topAnchor.constraint(equalTo: sheetView.topAnchor, constant: 10),
            grabber.centerXAnchor.constraint(equalTo: sheetView.centerXAnchor),
            grabber.widthAnchor.constraint(equalToConstant: 36),
            grabber.heightAnchor.constraint(equalToConstant: 4),

            stack.topAnchor.constraint(equalTo: grabber.bottomAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: sheetView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: sheetView.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: sheetView.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])
    }

    private func makeOptionRow(
        iconName: String,
        title: String,
        subtitle: String,
        action: Selector
    ) -> UIControl {
        let container = UIControl()
        container.backgroundColor = AppColors.surface
        container.layer.cornerRadius = 14
        container.layer.borderWidth = 1
        container.layer.borderColor = AppColors.border.cgColor
        container.translatesAutoresizingMaskIntoConstraints = false
        container.heightAnchor.constraint(equalToConstant: 60).isActive = true
        container.addTarget(self, action: action, for: .touchUpInside)

        let iconBadge = UIView()
        iconBadge.backgroundColor = AppColors.textBackground
        iconBadge.layer.cornerRadius = 10
        iconBadge.isUserInteractionEnabled = false
        iconBadge.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(systemName: iconName))
        iconView.tintColor = AppColors.royalBlue
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconBadge.addSubview(iconView)

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = AppFonts.custom(.semiBold, size: 15)
        titleLabel.textColor = AppColors.textPrimary

        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitle
        subtitleLabel.font = AppFonts.custom(.regular, size: 12)
        subtitleLabel.textColor = AppColors.textSecondary

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.isUserInteractionEnabled = false
        textStack.translatesAutoresizingMaskIntoConstraints = false

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = AppColors.textSecondary
        chevron.contentMode = .scaleAspectFit
        chevron.isUserInteractionEnabled = false
        chevron.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(iconBadge)
        container.addSubview(textStack)
        container.addSubview(chevron)

        NSLayoutConstraint.activate([
            iconBadge.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            iconBadge.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            iconBadge.widthAnchor.constraint(equalToConstant: 38),
            iconBadge.heightAnchor.constraint(equalToConstant: 38),

            iconView.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18),

            textStack.leadingAnchor.constraint(equalTo: iconBadge.trailingAnchor, constant: 12),
            textStack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            textStack.trailingAnchor.constraint(lessThanOrEqualTo: chevron.leadingAnchor, constant: -8),

            chevron.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
            chevron.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 12),
            chevron.heightAnchor.constraint(equalToConstant: 14)
        ])

        return container
    }

    private func dismissSheet(completion: (() -> Void)? = nil) {
        UIView.animate(withDuration: 0.2, animations: {
            self.sheetView.transform = CGAffineTransform(translationX: 0, y: 320)
            self.dimView.alpha = 0
        }, completion: { _ in
            self.dismiss(animated: false, completion: completion)
        })
    }

    @objc private func handleCameraSelected() {
        dismissSheet { [onSelectSource] in
            onSelectSource(.camera)
        }
    }

    @objc private func handleGallerySelected() {
        dismissSheet { [onSelectSource] in
            onSelectSource(.photoLibrary)
        }
    }

    @objc private func handleCancel() {
        dismissSheet()
    }
}

// MARK: - UICollectionViewDataSource & UICollectionViewDelegateFlowLayout

extension ProfileController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.numberOfVerificationItems()
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {
        guard let item = viewModel.verificationItem(at: indexPath),
              let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: ProfileDetailCollectionViewCell.reuseIdentifier,
                for: indexPath
              ) as? ProfileDetailCollectionViewCell else {
            return UICollectionViewCell()
        }

        let isLastItem = indexPath.item == viewModel.numberOfVerificationItems() - 1
        cell.configure(with: item, showSeparator: !isLastItem)
        return cell
    }

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        let itemCount = max(viewModel.numberOfVerificationItems(), 1)
        let width = floor(collectionView.bounds.width / CGFloat(itemCount))
        let height = collectionView.bounds.height
        return CGSize(width: width, height: height)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let fallbackImage = viewModel.profile.map {
            makeInitialsImage(initials: $0.initials, backgroundColor: AppColors.royalBlue)
        }
        viewModel.presentVerificationSheet(
            at: indexPath.item,
            profileImage: selectedProfileImage,
            fallbackImage: fallbackImage
        )
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension ProfileController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.numberOfDocuments()
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let document = viewModel.document(at: indexPath),
              let cell = tableView.dequeueReusableCell(
                withIdentifier: ProfileDocumentTableViewCell.reuseIdentifier,
                for: indexPath
              ) as? ProfileDocumentTableViewCell else {
            return UITableViewCell()
        }

        cell.configure(with: document)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.row == 0 {
            guard let vc = storyboard?.instantiateViewController(withIdentifier: "PersonalDetailController") as? PersonalDetailController else { return }
            vc.viewModel = PersonalDetailViewModel(initialData: viewModel.rawJobProfileData)
            navigationController?.pushViewController(vc, animated: true)
        } else if indexPath.row == 1 {
            guard let vc = storyboard?.instantiateViewController(withIdentifier: "ProfessionalDetailController") as? ProfessionalDetailController else { return }
            vc.viewModel = ProfessionalDetailViewModel(initialData: viewModel.rawJobProfileData)
            navigationController?.pushViewController(vc, animated: true)
        } else if indexPath.row == 2 {
            guard let vc = storyboard?.instantiateViewController(withIdentifier: "DocumentController") as? DocumentController else { return }
            navigationController?.pushViewController(vc, animated: true)
        } else if indexPath.row == 3 {
            guard let vc = storyboard?.instantiateViewController(withIdentifier: "BankDetailController") as? BankDetailController else { return }
            navigationController?.pushViewController(vc, animated: true)
        } else if indexPath.row == 4 {
            guard let vc = storyboard?.instantiateViewController(withIdentifier: "FamilyDetailController") as? FamilyDetailController else { return }
            navigationController?.pushViewController(vc, animated: true)
        } else if indexPath.row == 5 {
            guard let vc = storyboard?.instantiateViewController(withIdentifier: "CommunicationDetailController") as? CommunicationDetailController else { return }
            navigationController?.pushViewController(vc, animated: true)
        } else if indexPath.row == 6 {
            guard let vc = storyboard?.instantiateViewController(withIdentifier: "PhysicalDetailController") as? PhysicalDetailController else { return }
            navigationController?.pushViewController(vc, animated: true)
        }
    }
}
