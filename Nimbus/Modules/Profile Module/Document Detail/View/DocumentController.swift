//
//  DocumentController.swift
//  Nimbus
//  Created by Canticle Technologies on 24/12/26.
//

import UIKit

class DocumentController: UIViewController {

    // MARK: - Constants

    private enum Constants {
        static let screenTitle = "Document Detail"
        static let gridColumns: CGFloat = 2
        static let gridRowHeight: CGFloat = 158
        static let gridSpacing: CGFloat = 6
        static let gridInset: CGFloat = 6
        static let tableEstimatedRowHeight: CGFloat = 128
    }

    // MARK: - Outlets

    @IBOutlet weak var personalView: UIView!
    @IBOutlet weak var tblViewDetails: UITableView!
    @IBOutlet weak var detailView: UIView!
    @IBOutlet weak var collectionViewPersonal: UICollectionView!

    // MARK: - Properties

    var viewModel: DocumentViewModelProtocol = DocumentViewModel()
    private var lastCollectionViewSize: CGSize = .zero
    private var personalViewHeightConstraint: NSLayoutConstraint?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNavigationBar()
        setupCollectionView()
        setupTableView()
        bindViewModel()
        viewModel.loadDocuments()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if collectionViewPersonal.bounds.size != lastCollectionViewSize {
            lastCollectionViewSize = collectionViewPersonal.bounds.size
            collectionViewPersonal.collectionViewLayout.invalidateLayout()
        }
    }

    // MARK: - Setup

    private func setupUI() {
        personalView.superview?.backgroundColor = .clear
        personalView.backgroundColor = .white
        detailView.backgroundColor = .white
        personalView.setCornerRadius(12)
        personalView.addShadow()
        detailView.setCornerRadius(12)
        detailView.addShadow()
    }

    private func setupNavigationBar() {
        CommonNavigationBar.attach(
            to: self,
            title: viewModel.screenTitle,
            titleAlignment: .left,
            leftSystemIcon: "chevron.left",
            onLeftTap: { [weak self] in
                self?.handleBackAction()
            }
        )
    }

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                if self.viewModel.attachmentItems.isEmpty {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            self?.updatePersonalCollectionHeight()
            self?.collectionViewPersonal.reloadData()
            self?.collectionViewPersonal.collectionViewLayout.invalidateLayout()
            self?.tblViewDetails.reloadData()
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            self?.showAlert(title: title, message: message)
        }
    }

    private func setupCollectionView() {
        personalViewHeightConstraint = personalView.constraints.first {
            $0.firstAttribute == .height && $0.secondItem == nil
        }

        collectionViewPersonal.backgroundColor = .clear
        collectionViewPersonal.isScrollEnabled = false
        collectionViewPersonal.clipsToBounds = false
        collectionViewPersonal.showsVerticalScrollIndicator = false
        collectionViewPersonal.showsHorizontalScrollIndicator = false

        if let flowLayout = collectionViewPersonal.collectionViewLayout as? UICollectionViewFlowLayout {
            flowLayout.scrollDirection = .vertical
            flowLayout.estimatedItemSize = .zero
            flowLayout.minimumLineSpacing = Constants.gridSpacing
            flowLayout.minimumInteritemSpacing = Constants.gridSpacing
            flowLayout.sectionInset = UIEdgeInsets(
                top: Constants.gridInset,
                left: Constants.gridInset,
                bottom: Constants.gridInset,
                right: Constants.gridInset
            )
        }

        collectionViewPersonal.delegate = self
        collectionViewPersonal.dataSource = self
        updatePersonalCollectionHeight()
    }

    private func updatePersonalCollectionHeight() {
        let count = max(viewModel.authorizationItems.count, 1)
        let columns = Int(Constants.gridColumns)
        let rows = CGFloat((count + columns - 1) / columns)
        let totalHeight = (Constants.gridInset * 2)
            + (rows * Constants.gridRowHeight)
            + (max(rows - 1, 0) * Constants.gridSpacing)
        personalViewHeightConstraint?.constant = totalHeight
        if view.window != nil {
            view.layoutIfNeeded()
        }
    }

    private func setupTableView() {
        tblViewDetails.backgroundColor = .clear
        tblViewDetails.separatorStyle = .none
        tblViewDetails.showsVerticalScrollIndicator = false
        tblViewDetails.allowsSelection = false
        tblViewDetails.rowHeight = UITableView.automaticDimension
        tblViewDetails.estimatedRowHeight = Constants.tableEstimatedRowHeight
        tblViewDetails.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 16, right: 0)
        tblViewDetails.delegate = self
        tblViewDetails.dataSource = self
    }

    // MARK: - Actions

    private func handleBackAction() {
        if let navController = navigationController, navController.viewControllers.count > 1 {
            navController.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func presentPreview(imageURLString: String?, title: String) {
        guard let urlString = imageURLString?.trimmingCharacters(in: .whitespacesAndNewlines),
              !urlString.isEmpty else {
            showAlert(title: title, message: "No document image available to preview.")
            return
        }
        let documentViewVC = DocumentViewController(documentURLString: urlString, documentTitle: title)
        if let navigationController = navigationController {
            documentViewVC.hidesBottomBarWhenPushed = true
            navigationController.pushViewController(documentViewVC, animated: true)
        } else {
            documentViewVC.modalPresentationStyle = .fullScreen
            present(documentViewVC, animated: true)
        }
    }
}

// MARK: - UICollectionViewDataSource & UICollectionViewDelegateFlowLayout

extension DocumentController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.authorizationItems.count
    }

    func collectionView(_ collectionView: UICollectionView,cellForItemAt indexPath: IndexPath) -> UICollectionViewCell{
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier:PersonalCollectionViewCell.reuseIdentifier,for: indexPath) as? PersonalCollectionViewCell else {return UICollectionViewCell()}

        let item = viewModel.authorizationItems[indexPath.item]
        cell.configure(with: item)
        cell.onInfoTapped = { [weak self] in
            self?.showAlert(
                title: item.title,
                message: item.infoMessage ?? "Verification information."
            )
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let item = viewModel.authorizationItems[indexPath.item]
        guard let urlString = item.imageURL,
              !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            showAlert(title: item.title, message: "No image uploaded for \(item.title).")
            return
        }
        presentPreview(imageURLString: urlString, title: item.title)
    }

    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,sizeForItemAt indexPath: IndexPath) -> CGSize {
        let count = max(viewModel.authorizationItems.count, 1)
        let columns = Int(Constants.gridColumns)
        let rows = CGFloat((count + columns - 1) / columns)

        let horizontalInsets = Constants.gridInset * 2
        let verticalInsets = Constants.gridInset * 2
        let totalHorizontalSpacing = horizontalInsets + Constants.gridSpacing * (Constants.gridColumns - 1)
        let totalVerticalSpacing = verticalInsets + Constants.gridSpacing * max(rows - 1, 0)

        let width = floor((collectionView.bounds.width - totalHorizontalSpacing) / Constants.gridColumns)
        let availableHeight = floor((collectionView.bounds.height - totalVerticalSpacing) / rows)
        let height = availableHeight > 0 ? availableHeight : Constants.gridRowHeight
        return CGSize(width: max(width, 0), height: max(height, 0))
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension DocumentController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.attachmentItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: AttachmentTableViewCell.reuseIdentifier,for: indexPath) as? AttachmentTableViewCell else {return UITableViewCell()}

        let item = viewModel.attachmentItems[indexPath.row]
        cell.configure(with: item)
        cell.onViewTapped = { [weak self] in
            self?.presentPreview(imageURLString: item.imageURL, title: item.title)
        }
        return cell
    }
}
