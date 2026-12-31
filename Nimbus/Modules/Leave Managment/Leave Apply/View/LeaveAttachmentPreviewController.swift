//
//  LeaveAttachmentPreviewController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 29/12/26.
//

import PDFKit
import UIKit

//final class LeaveAttachmentPreviewController: UIViewController {
//
//    private let attachment: LeaveHistoryAttachment
//
//    private let contentContainer = UIView()
//    private let scrollView = UIScrollView()
//    private let imageView = UIImageView()
//    private let pdfView = PDFView()
//    private let messageLabel = UILabel()
//    private var activeTask: URLSessionDataTask?
//
//    init(attachment: LeaveHistoryAttachment) {
//        self.attachment = attachment
//        super.init(nibName: nil, bundle: nil)
//    }
//
//    @available(*, unavailable)
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//
//    deinit {
//        activeTask?.cancel()
//    }
//
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        view.backgroundColor = AppColors.background
//
//        let navBar = CommonNavigationBar.attach(
//            to: self,
//            title: attachment.displayFileName,
//            titleAlignment: .left,
//            leftSystemIcon: "chevron.left"
//        )
//
//        setupViews(below: navBar)
//        loadAttachment()
//    }
//
//    private func setupViews(below navBar: CommonNavigationBar) {
//        contentContainer.translatesAutoresizingMaskIntoConstraints = false
//        contentContainer.backgroundColor = AppColors.surface
//        view.addSubview(contentContainer)
//
//        scrollView.translatesAutoresizingMaskIntoConstraints = false
//        scrollView.delegate = self
//        scrollView.minimumZoomScale = 1.0
//        scrollView.maximumZoomScale = 4.0
//        scrollView.showsHorizontalScrollIndicator = false
//        scrollView.showsVerticalScrollIndicator = false
//        scrollView.isHidden = true
//
//        imageView.translatesAutoresizingMaskIntoConstraints = false
//        imageView.contentMode = .scaleAspectFit
//        scrollView.addSubview(imageView)
//
//        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap))
//        doubleTap.numberOfTapsRequired = 2
//        scrollView.addGestureRecognizer(doubleTap)
//
//        pdfView.translatesAutoresizingMaskIntoConstraints = false
//        pdfView.autoScales = true
//        pdfView.backgroundColor = AppColors.surface
//        pdfView.isHidden = true
//
//        messageLabel.translatesAutoresizingMaskIntoConstraints = false
//        messageLabel.font = AppFonts.subheadline
//        messageLabel.textColor = AppColors.textSecondary
//        messageLabel.textAlignment = .center
//        messageLabel.numberOfLines = 0
//        messageLabel.isHidden = true
//
//        contentContainer.addSubviews(scrollView, pdfView, messageLabel)
//
//        NSLayoutConstraint.activate([
//            contentContainer.topAnchor.constraint(equalTo: navBar.bottomAnchor),
//            contentContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
//            contentContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
//            contentContainer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
//
//            scrollView.topAnchor.constraint(equalTo: contentContainer.topAnchor),
//            scrollView.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
//            scrollView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
//            scrollView.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
//
//            imageView.topAnchor.constraint(equalTo: scrollView.topAnchor),
//            imageView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
//            imageView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
//            imageView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
//            imageView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
//            imageView.heightAnchor.constraint(equalTo: scrollView.heightAnchor),
//
//            pdfView.topAnchor.constraint(equalTo: contentContainer.topAnchor),
//            pdfView.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
//            pdfView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
//            pdfView.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
//
//            messageLabel.centerYAnchor.constraint(equalTo: contentContainer.centerYAnchor),
//            messageLabel.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor, constant: 24),
//            messageLabel.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor, constant: -24)
//        ])
//    }
//
//    private func loadAttachment() {
//        switch attachment {
//        case .localFile(let file):
//            renderData(file.data, mimeType: file.mimeType, fileName: file.fileName)
//
//        case .remoteURL(let rawURLString, let fileName):
//            guard let url = LeaveApproverVisualHelper.resolvedURL(from: rawURLString) else {
//                showMessage("Invalid attachment URL.")
//                return
//            }
//
//            showLoadingHUD(message: "Loading attachment...")
//            activeTask = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
//                DispatchQueue.main.async {
//                    guard let self = self else { return }
//                    self.hideLoadingHUD()
//
//                    if let error = error {
//                        self.showMessage(error.localizedDescription)
//                        return
//                    }
//                    if let httpResponse = response as? HTTPURLResponse,
//                       !(200...299).contains(httpResponse.statusCode) {
//                        self.showMessage("Unable to load attachment (HTTP \(httpResponse.statusCode)).")
//                        return
//                    }
//                    guard let data = data, !data.isEmpty else {
//                        self.showMessage("Attachment file is empty.")
//                        return
//                    }
//                    self.renderData(
//                        data,
//                        mimeType: response?.mimeType,
//                        fileName: fileName ?? url.lastPathComponent
//                    )
//                }
//            }
//            activeTask?.resume()
//        }
//    }
//
//    private func renderData(_ data: Data, mimeType: String?, fileName: String?) {
//        let isPDF = (mimeType?.lowercased().contains("pdf") == true)
//            || (fileName?.lowercased().hasSuffix(".pdf") == true)
//            || data.starts(with: Data("%PDF".utf8))
//
//        if isPDF, let pdfDocument = PDFDocument(data: data) {
//            pdfView.document = pdfDocument
//            pdfView.isHidden = false
//            scrollView.isHidden = true
//            messageLabel.isHidden = true
//            return
//        }
//
//        if let image = UIImage(data: data) {
//            imageView.image = image
//            scrollView.zoomScale = 1.0
//            scrollView.isHidden = false
//            pdfView.isHidden = true
//            messageLabel.isHidden = true
//            return
//        }
//
//        showMessage("Unsupported attachment format.")
//    }
//
//    private func showMessage(_ text: String) {
//        messageLabel.text = text
//        messageLabel.isHidden = false
//        scrollView.isHidden = true
//        pdfView.isHidden = true
//    }
//
//    @objc private func handleDoubleTap() {
//        if scrollView.zoomScale > 1.0 {
//            scrollView.setZoomScale(1.0, animated: true)
//        } else {
//            scrollView.setZoomScale(2.2, animated: true)
//        }
//    }
//}

//extension LeaveAttachmentPreviewController: UIScrollViewDelegate {
//    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
//        return imageView
//    }
//}
