//
//  DocumentViewController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import PDFKit
import Photos
import UIKit

final class DocumentViewController: UIViewController {

    // MARK: - Types

    private enum LoadedDocument {
        case image(image: UIImage, data: Data, fileExtension: String)
        case pdf(document: PDFDocument, data: Data, fileExtension: String)

        var rawData: Data {
            switch self {
            case .image(_, let data, _), .pdf(_, let data, _):
                return data
            }
        }

        var fileExtension: String {
            switch self {
            case .image(_, _, let ext), .pdf(_, _, let ext):
                return ext
            }
        }
    }

    // MARK: - Constants

    private enum Constants {
        static let headerTitle = "Document View"
        static let navBarHeight = CommonNavigationBar.defaultHeight
        static let buttonSize: CGFloat = 40
        static let buttonCornerRadius: CGFloat = 12
        static let horizontalPadding: CGFloat = 16
        static let minZoomScale: CGFloat = 1.0
        static let maxZoomScale: CGFloat = 4.0
        static let doubleTapZoomScale: CGFloat = 2.5
        static let requestTimeout: TimeInterval = 30.0
    }

    // MARK: - Properties

    private let documentURLString: String
    private let documentTitle: String?
    private let localFile: (data: Data, fileName: String, mimeType: String?)?

    private var loadedDocument: LoadedDocument?
    private var downloadTask: URLSessionDataTask?
    private var temporaryShareFileURL: URL?

    // MARK: - Header UI

    private let headerView: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.background
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let backButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        button.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
        button.backgroundColor = AppColors.cardSurface
        button.tintColor = AppColors.textPrimary
        button.setCornerRadius(Constants.buttonCornerRadius)
        button.accessibilityLabel = "Back"
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = Constants.headerTitle
        label.font = AppFonts.title2
        label.textColor = AppColors.textPrimary
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let downloadButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        button.setImage(UIImage(systemName: "arrow.down.to.line", withConfiguration: config), for: .normal)
        button.backgroundColor = AppColors.cardSurface
        button.tintColor = AppColors.textPrimary
        button.setCornerRadius(Constants.buttonCornerRadius)
        button.accessibilityLabel = "Download Document"
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let shareButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        button.setImage(UIImage(systemName: "square.and.arrow.up", withConfiguration: config), for: .normal)
        button.backgroundColor = AppColors.cardSurface
        button.tintColor = AppColors.textPrimary
        button.setCornerRadius(Constants.buttonCornerRadius)
        button.accessibilityLabel = "Share Document"
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let separatorView: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.separator
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    // MARK: - Content UI

    private let contentContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let scrollView: UIScrollView = {
        let scroll = UIScrollView()
        scroll.minimumZoomScale = Constants.minZoomScale
        scroll.maximumZoomScale = Constants.maxZoomScale
        scroll.bouncesZoom = true
        scroll.showsHorizontalScrollIndicator = false
        scroll.showsVerticalScrollIndicator = false
        scroll.backgroundColor = .white
        scroll.isHidden = true
        scroll.translatesAutoresizingMaskIntoConstraints = false
        return scroll
    }()

    private let imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.isUserInteractionEnabled = true
        imageView.backgroundColor = .white
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let pdfView: PDFView = {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = .white
        view.isHidden = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.color = AppColors.royalBlue
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        return indicator
    }()

    private let statusLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.custom(.medium, size: 14)
        label.textColor = AppColors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let retryButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = AppColors.royalBlue
        config.baseForegroundColor = .white
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20)
        var titleAttr = AttributedString("Retry")
        titleAttr.font = AppFonts.custom(.semiBold, size: 14)
        config.attributedTitle = titleAttr
        let button = UIButton(configuration: config)
        button.isHidden = true
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let toastContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.84)
        view.layer.cornerRadius = 18
        view.clipsToBounds = true
        view.alpha = 0
        view.isHidden = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let toastLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.custom(.medium, size: 13)
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // MARK: - Initialization

    init(documentURLString: String, documentTitle: String? = nil) {
        self.documentURLString = documentURLString
        self.documentTitle = documentTitle
        self.localFile = nil
        super.init(nibName: nil, bundle: nil)
    }

    init(fileData: Data, fileName: String, mimeType: String? = nil, documentTitle: String? = nil) {
        self.documentURLString = ""
        self.documentTitle = documentTitle ?? fileName
        self.localFile = (data: fileData, fileName: fileName, mimeType: mimeType)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        downloadTask?.cancel()
        cleanupTemporaryFile()
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        setupActions()
        setActionButtonsEnabled(false)
        loadDocument()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    // MARK: - Setup

    private func setupViews() {
        view.backgroundColor = AppColors.background

        view.addSubview(headerView)
        view.addSubview(contentContainerView)
        view.addSubview(toastContainerView)
        toastContainerView.addSubview(toastLabel)

        headerView.addSubviews(backButton, titleLabel, downloadButton, shareButton, separatorView)

        contentContainerView.addSubviews(scrollView, pdfView, activityIndicator, statusLabel, retryButton)
        scrollView.addSubview(imageView)

        scrollView.delegate = self

        let separatorHeight = 1.0 / max(view.window?.windowScene?.screen.scale ?? traitCollection.displayScale, 1.0)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: Constants.navBarHeight),

            backButton.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: Constants.horizontalPadding),
            backButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            backButton.widthAnchor.constraint(equalToConstant: Constants.buttonSize),
            backButton.heightAnchor.constraint(equalToConstant: Constants.buttonSize),

            shareButton.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -Constants.horizontalPadding),
            shareButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            shareButton.widthAnchor.constraint(equalToConstant: Constants.buttonSize),
            shareButton.heightAnchor.constraint(equalToConstant: Constants.buttonSize),

            downloadButton.trailingAnchor.constraint(equalTo: shareButton.leadingAnchor, constant: -8),
            downloadButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            downloadButton.widthAnchor.constraint(equalToConstant: Constants.buttonSize),
            downloadButton.heightAnchor.constraint(equalToConstant: Constants.buttonSize),

            titleLabel.leadingAnchor.constraint(equalTo: backButton.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: downloadButton.leadingAnchor, constant: -12),
            titleLabel.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            separatorView.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            separatorView.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            separatorView.bottomAnchor.constraint(equalTo: headerView.bottomAnchor),
            separatorView.heightAnchor.constraint(equalToConstant: separatorHeight),

            contentContainerView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            contentContainerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentContainerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentContainerView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            scrollView.topAnchor.constraint(equalTo: contentContainerView.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: contentContainerView.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: contentContainerView.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: contentContainerView.safeAreaLayoutGuide.bottomAnchor),

            imageView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            imageView.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor),
            imageView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),

            pdfView.topAnchor.constraint(equalTo: contentContainerView.topAnchor),
            pdfView.leadingAnchor.constraint(equalTo: contentContainerView.leadingAnchor),
            pdfView.trailingAnchor.constraint(equalTo: contentContainerView.trailingAnchor),
            pdfView.bottomAnchor.constraint(equalTo: contentContainerView.safeAreaLayoutGuide.bottomAnchor),

            activityIndicator.centerXAnchor.constraint(equalTo: contentContainerView.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: contentContainerView.centerYAnchor),

            statusLabel.topAnchor.constraint(equalTo: activityIndicator.bottomAnchor, constant: 12),
            statusLabel.leadingAnchor.constraint(equalTo: contentContainerView.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(equalTo: contentContainerView.trailingAnchor, constant: -24),

            retryButton.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 16),
            retryButton.centerXAnchor.constraint(equalTo: contentContainerView.centerXAnchor),

            toastContainerView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            toastContainerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),
            toastContainerView.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            toastContainerView.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),

            toastLabel.topAnchor.constraint(equalTo: toastContainerView.topAnchor, constant: 9),
            toastLabel.bottomAnchor.constraint(equalTo: toastContainerView.bottomAnchor, constant: -9),
            toastLabel.leadingAnchor.constraint(equalTo: toastContainerView.leadingAnchor, constant: 18),
            toastLabel.trailingAnchor.constraint(equalTo: toastContainerView.trailingAnchor, constant: -18)
        ])
    }

    private func setupActions() {
        backButton.addTarget(self, action: #selector(handleBackTap), for: .touchUpInside)
        downloadButton.addTarget(self, action: #selector(handleDownloadTap), for: .touchUpInside)
        shareButton.addTarget(self, action: #selector(handleShareTap), for: .touchUpInside)
        retryButton.addTarget(self, action: #selector(handleRetryTap), for: .touchUpInside)

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        scrollView.addGestureRecognizer(doubleTap)
    }

    private func setActionButtonsEnabled(_ isEnabled: Bool) {
        let alpha: CGFloat = isEnabled ? 1.0 : 0.45
        downloadButton.isEnabled = isEnabled
        shareButton.isEnabled = isEnabled
        downloadButton.alpha = alpha
        shareButton.alpha = alpha
    }

    // MARK: - Data Loading

    private func loadDocument() {
        if let localFile = localFile {
            downloadTask?.cancel()
            loadedDocument = nil
            setActionButtonsEnabled(false)
            scrollView.isHidden = true
            pdfView.isHidden = true
            retryButton.isHidden = true
            statusLabel.isHidden = true
            activityIndicator.stopAnimating()

            let localURL = URL(fileURLWithPath: localFile.fileName)
            renderDocument(data: localFile.data, url: localURL, mimeType: localFile.mimeType)
            return
        }

        guard let url = resolvedURL(from: documentURLString) else {
            showErrorState(message: "Invalid document URL.")
            return
        }

        downloadTask?.cancel()
        loadedDocument = nil
        setActionButtonsEnabled(false)

        scrollView.isHidden = true
        pdfView.isHidden = true
        retryButton.isHidden = true
        statusLabel.text = "Loading document..."
        statusLabel.isHidden = false
        activityIndicator.startAnimating()

        var request = URLRequest(url: url)
        request.timeoutInterval = Constants.requestTimeout

        downloadTask = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.activityIndicator.stopAnimating()

                if let error = error as NSError?, error.code == NSURLErrorCancelled {
                    return
                }

                if let httpResponse = response as? HTTPURLResponse,
                   !(200...299).contains(httpResponse.statusCode) {
                    self.showErrorState(message: "Unable to load document (HTTP \(httpResponse.statusCode)).")
                    return
                }

                guard error == nil, let data = data, !data.isEmpty else {
                    self.showErrorState(message: error?.localizedDescription ?? "Unable to load document.")
                    return
                }

                self.renderDocument(data: data, url: url, mimeType: response?.mimeType)
            }
        }
        downloadTask?.resume()
    }

    private func renderDocument(data: Data, url: URL, mimeType: String?) {
        let isPDFData = isPDF(data: data, url: url, mimeType: mimeType)

        if isPDFData, let pdfDocument = PDFDocument(data: data) {
            loadedDocument = .pdf(document: pdfDocument, data: data, fileExtension: "pdf")
            statusLabel.isHidden = true
            retryButton.isHidden = true
            scrollView.isHidden = true
            pdfView.document = pdfDocument
            pdfView.isHidden = false
            setActionButtonsEnabled(true)
            return
        }

        if let image = UIImage(data: data) {
            let fileExtension = resolvedFileExtension(url: url, mimeType: mimeType, defaultExtension: "jpg")
            loadedDocument = .image(image: image, data: data, fileExtension: fileExtension)
            statusLabel.isHidden = true
            retryButton.isHidden = true
            pdfView.isHidden = true
            scrollView.zoomScale = Constants.minZoomScale
            imageView.image = image
            scrollView.isHidden = false
            setActionButtonsEnabled(true)
            return
        }

        showErrorState(message: "Unable to display this document format.")
    }

    private func showErrorState(message: String) {
        loadedDocument = nil
        setActionButtonsEnabled(false)
        scrollView.isHidden = true
        pdfView.isHidden = true
        statusLabel.text = message
        statusLabel.isHidden = false
        retryButton.isHidden = false
    }

    // MARK: - Download & Share Helpers

    private func saveImageToPhotoLibrary(_ image: UIImage) {
        let saveAction: () -> Void = { [weak self] in
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }) { success, error in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if success {
                        self.showToast(message: "Saved to Photos")
                    } else {
                        let message = error?.localizedDescription ?? "Unable to save image to Photos."
                        self.showAlert(title: "Download Failed", message: message)
                    }
                }
            }
        }

        let currentStatus = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        switch currentStatus {
        case .authorized, .limited:
            saveAction()

        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] newStatus in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if newStatus == .authorized || newStatus == .limited {
                        saveAction()
                    } else {
                        self.offerFilesFallbackOrSettings()
                    }
                }
            }

        case .denied, .restricted:
            offerFilesFallbackOrSettings()

        @unknown default:
            offerFilesFallbackOrSettings()
        }
    }

    private func offerFilesFallbackOrSettings() {
        let alert = UIAlertController(
            title: "Photos Access Denied",
            message: "Allow Photos permission in Settings to save images directly, or save the document to Files.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Save to Files", style: .default) { [weak self] _ in
            guard let self = self, let document = self.loadedDocument else { return }
            self.exportDocumentToFiles(document)
        })
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    private func exportDocumentToFiles(_ document: LoadedDocument) {
        guard let fileURL = writeTemporaryFile(for: document) else {
            showAlert(title: "Download Failed", message: "Could not prepare document file for export.")
            return
        }

        let picker = UIDocumentPickerViewController(forExporting: [fileURL], asCopy: true)
        picker.delegate = self
        if let popover = picker.popoverPresentationController {
            popover.sourceView = downloadButton
            popover.sourceRect = downloadButton.bounds
        }
        present(picker, animated: true)
    }

    private func writeTemporaryFile(for document: LoadedDocument) -> URL? {
        cleanupTemporaryFile()

        let baseName = sanitizedFileBaseName()
        let fileName = "\(baseName).\(document.fileExtension)"
        let directory = FileManager.default.temporaryDirectory
        let fileURL = directory.appendingPathComponent(fileName)

        do {
            try document.rawData.write(to: fileURL, options: .atomic)
            temporaryShareFileURL = fileURL
            return fileURL
        } catch {
            return nil
        }
    }

    private func cleanupTemporaryFile() {
        guard let url = temporaryShareFileURL else { return }
        try? FileManager.default.removeItem(at: url)
        temporaryShareFileURL = nil
    }

    private func sanitizedFileBaseName() -> String {
        let rawTitle = documentTitle?.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackLocalName = localFile.map {
            URL(fileURLWithPath: $0.fileName)
                .deletingPathExtension()
                .lastPathComponent
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let fallbackURLName = resolvedURL(from: documentURLString)?
            .deletingPathExtension()
            .lastPathComponent
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let source = (rawTitle?.isEmpty == false ? rawTitle : (fallbackLocalName?.isEmpty == false ? fallbackLocalName : fallbackURLName)) ?? "Document"
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_ "))
        let filteredScalars = source.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" }
        let cleaned = String(filteredScalars)
            .replacingOccurrences(of: " ", with: "_")
            .trimmingCharacters(in: CharacterSet(charactersIn: "_"))

        return cleaned.isEmpty ? "Document" : cleaned
    }

    private func resolvedURL(from urlString: String) -> URL? {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed) {
            return url
        }
        if let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            return URL(string: encoded)
        }
        return nil
    }

    private func isPDF(data: Data, url: URL, mimeType: String?) -> Bool {
        if mimeType?.lowercased().contains("pdf") == true {
            return true
        }
        if url.pathExtension.lowercased() == "pdf" {
            return true
        }
        let pdfSignature = Data("%PDF".utf8)
        return data.prefix(pdfSignature.count) == pdfSignature
    }

    private func resolvedFileExtension(url: URL, mimeType: String?, defaultExtension: String) -> String {
        let pathExt = url.pathExtension.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !pathExt.isEmpty {
            return pathExt
        }
        switch mimeType?.lowercased() {
        case "image/png":
            return "png"
        case "image/heic":
            return "heic"
        case "image/webp":
            return "webp"
        case "application/pdf":
            return "pdf"
        default:
            return defaultExtension
        }
    }

    private func showToast(message: String) {
        toastLabel.text = message
        toastContainerView.isHidden = false
        toastContainerView.alpha = 0

        UIView.animate(withDuration: 0.2, animations: {
            self.toastContainerView.alpha = 1
        }) { _ in
            UIView.animate(withDuration: 0.25, delay: 1.6, options: .curveEaseOut, animations: {
                self.toastContainerView.alpha = 0
            }) { _ in
                self.toastContainerView.isHidden = true
            }
        }
    }

    // MARK: - Actions

    @objc private func handleBackTap() {
        if let nav = navigationController, nav.viewControllers.first != self {
            nav.popViewController(animated: true)
        } else if presentingViewController != nil {
            dismiss(animated: true)
        }
    }

    @objc private func handleDownloadTap() {
        guard let document = loadedDocument else {
            showAlert(title: "Please Wait", message: "Document is still loading.")
            return
        }

        switch document {
        case .image(let image, _, _):
            saveImageToPhotoLibrary(image)

        case .pdf:
            exportDocumentToFiles(document)
        }
    }

    @objc private func handleShareTap() {
        guard let document = loadedDocument else {
            showAlert(title: "Please Wait", message: "Document is still loading.")
            return
        }

        let activityItems: [Any]
        if let fileURL = writeTemporaryFile(for: document) {
            activityItems = [fileURL]
        } else if case .image(let image, _, _) = document {
            activityItems = [image]
        } else {
            showAlert(title: "Share Failed", message: "Could not prepare document for sharing.")
            return
        }

        let activityVC = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = shareButton
            popover.sourceRect = shareButton.bounds
        }
        present(activityVC, animated: true)
    }

    @objc private func handleRetryTap() {
        loadDocument()
    }

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        if scrollView.zoomScale > scrollView.minimumZoomScale {
            scrollView.setZoomScale(scrollView.minimumZoomScale, animated: true)
        } else {
            let point = gesture.location(in: imageView)
            let zoomScale = Constants.doubleTapZoomScale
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
}

// MARK: - UIScrollViewDelegate

extension DocumentViewController: UIScrollViewDelegate {

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        return imageView
    }
}

// MARK: - UIDocumentPickerDelegate

extension DocumentViewController: UIDocumentPickerDelegate {

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        showToast(message: "Saved to Files")
    }
}
