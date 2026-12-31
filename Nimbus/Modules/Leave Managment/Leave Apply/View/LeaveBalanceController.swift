//
//  LeaveBalanceController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 30/11/26.
//

import UIKit

class LeaveBalanceController: UIViewController {

    // MARK: - Outlets
    
    @IBOutlet weak var segmentLeave: UISegmentedControl!
    
    // Casual Leave Outlets
//    @IBOutlet weak var casualView: UIView!
//    @IBOutlet weak var lblMonths: UILabel!
//    @IBOutlet weak var lblAvailableBalance: UILabel!
//    @IBOutlet weak var lblClBalance: UILabel!
//    @IBOutlet weak var casualProgressView: UIProgressView!
//    @IBOutlet weak var lblUseLev: UILabel!
    
    // Short Leave Outlets
//    @IBOutlet weak var shortView: UIView!
//    @IBOutlet weak var lblResetDate: UILabel!
//    @IBOutlet weak var lblShortAvail: UILabel!
//    @IBOutlet weak var lblShortLeave: UILabel!
//    @IBOutlet weak var lblShortUse: UILabel!
//    @IBOutlet weak var lblSummaryShort: UILabel!
//    @IBOutlet weak var shortProgressView: UIProgressView!
    
    // Earned Leave Outlets
//    @IBOutlet weak var earnedView: UIView!
//    @IBOutlet weak var lblLocked: UILabel!
//    @IBOutlet weak var lblEarnSummary: UILabel!
    
    @IBOutlet weak var collectionViewCard: UICollectionView!
    
    // MARK: - Child Controller Containers
    
    private let applyContainerView = UIView()
    private let historyContainerView = UIView()
    private let approvalsContainerView = UIView()
    
    private(set) var applyVC: LeaveApplyController?
    private(set) var historyVC: LeaveHistoryController?
    private(set) var approvalsVC: LeaveApprovesController?
    
    private var viewModel: LeaveBalanceViewModelProtocol = LeaveBalanceViewModel()

    var initialSegmentIndex: Int = 0
    private var lastCollectionWidth: CGFloat = 0

    // MARK: - Configuration

    func configure(viewModel: LeaveBalanceViewModelProtocol) {
        self.viewModel = viewModel
    }
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupChildControllers()
        bindViewModel()
        switchToTab(index: initialSegmentIndex)
        viewModel.loadLeaveBalances()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updatePageVisibility(selectedIndex: segmentLeave.selectedSegmentIndex)
        if segmentLeave.selectedSegmentIndex == 0 && viewModel.hasLoadedData {
            viewModel.loadLeaveBalances()
        } else if segmentLeave.selectedSegmentIndex == 2 {
            historyVC?.refreshHistory(force: true)
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
//        updatePillCorners()
        if abs(collectionViewCard.bounds.width - lastCollectionWidth) > 0.5 {
            lastCollectionWidth = collectionViewCard.bounds.width
            collectionViewCard.collectionViewLayout.invalidateLayout()
        }
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        
        setupSegmentControl()
        setupCollectionView()
//        setupCardViews()
//        setupBadges()
//        setupProgressBars()
    }

    private func setupCollectionView() {
        collectionViewCard.delegate = self
        collectionViewCard.dataSource = self
        collectionViewCard.backgroundColor = .clear
        collectionViewCard.showsVerticalScrollIndicator = false
        collectionViewCard.showsHorizontalScrollIndicator = false

        if let flowLayout = collectionViewCard.collectionViewLayout as? UICollectionViewFlowLayout {
            flowLayout.estimatedItemSize = .zero
            flowLayout.scrollDirection = .vertical
        }
    }
    
    private func setupSegmentControl() {
        segmentLeave.selectedSegmentTintColor = .white
        segmentLeave.backgroundColor = AppColors.surfaceSecondary
        segmentLeave.layer.cornerRadius = 16
        segmentLeave.clipsToBounds = true

        if segmentLeave.numberOfSegments > 2 {
            segmentLeave.setTitle("My Request", forSegmentAt: 2)
        }
        if segmentLeave.numberOfSegments == 3 {
            segmentLeave.insertSegment(withTitle: "Approvals", at: 3, animated: false)
        } else if segmentLeave.numberOfSegments > 3 {
            segmentLeave.setTitle("Approvals", forSegmentAt: 3)
        }
        
        let normalAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: AppColors.textSecondary,
            .font: AppFonts.custom(.medium, size: 14)
        ]
        let selectedAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: AppColors.royalBlue,
            .font: AppFonts.custom(.bold, size: 14)
        ]
        
        segmentLeave.setTitleTextAttributes(normalAttributes, for: .normal)
        segmentLeave.setTitleTextAttributes(selectedAttributes, for: .selected)
        segmentLeave.selectedSegmentIndex = 0
    }
    
//    private func setupCardViews() {
//        let cards: [UIView] = [casualView, shortView, earnedView]
//        
//        for card in cards {
//            card.layer.cornerRadius = 16
//            card.layer.masksToBounds = true
//        }
//    }
    
//    private func setupBadges() {
//        let badges: [UILabel] = [lblMonths, lblResetDate, lblLocked]
//        
//        for badge in badges {
//            badge.layer.cornerRadius = 12.5
//            badge.layer.masksToBounds = true
//            badge.clipsToBounds = true
//        }
//    }
    
//    private func setupProgressBars() {
//        casualProgressView.setProgress(Float(1.5 / 3.5), animated: false)
//        casualProgressView.progressTintColor = AppColors.tealAccent
//        casualProgressView.trackTintColor = AppColors.border
//        casualProgressView.layer.cornerRadius = 5
//        casualProgressView.clipsToBounds = true
//        casualProgressView.layer.sublayers?.forEach { $0.cornerRadius = 5 }
//        casualProgressView.subviews.forEach { $0.clipsToBounds = true }
//        
//        shortProgressView.setProgress(Float(1.0 / 2.0), animated: false)
//        shortProgressView.progressTintColor = AppColors.tealAccent
//        shortProgressView.trackTintColor = AppColors.border
//        shortProgressView.layer.cornerRadius = 5
//        shortProgressView.clipsToBounds = true
//        shortProgressView.layer.sublayers?.forEach { $0.cornerRadius = 5 }
//        shortProgressView.subviews.forEach { $0.clipsToBounds = true }
//    }
    
//    private func updatePillCorners() {
//        guard !casualView.isHidden else { return }
//        
//        lblMonths.layer.cornerRadius = lblMonths.bounds.height / 2
//        lblResetDate.layer.cornerRadius = lblResetDate.bounds.height / 2
//        lblLocked.layer.cornerRadius = lblLocked.bounds.height / 2
//        
//        casualProgressView.layer.cornerRadius = casualProgressView.bounds.height / 2
//        casualProgressView.layer.sublayers?.forEach { $0.cornerRadius = casualProgressView.bounds.height / 2 }
//        shortProgressView.layer.cornerRadius = shortProgressView.bounds.height / 2
//        shortProgressView.layer.sublayers?.forEach { $0.cornerRadius = shortProgressView.bounds.height / 2 }
//    }
    
    // MARK: - Child Controllers Setup
    
    private func setupChildControllers() {
        // 1. Container view for Apply (placed below segmentLeave)
        addContainerView(
            applyContainerView,
            topAnchor: segmentLeave.bottomAnchor,
            topConstant: 12,
            backgroundColor: .clear
        )
        
        // 2. Container view for My Request / History (covers safe area so LeaveHistoryController shows its own full segmented header)
        addContainerView(
            historyContainerView,
            topAnchor: view.safeAreaLayoutGuide.topAnchor,
            backgroundColor: AppColors.background
        )
        
        // 3. Container view for Approvals (placed below segmentLeave)
        addContainerView(
            approvalsContainerView,
            topAnchor: segmentLeave.bottomAnchor,
            topConstant: 12,
            backgroundColor: AppColors.background
        )
        
        // 4. Embed LeaveApplyController
        if let apply = storyboard?.instantiateViewController(withIdentifier: "LeaveApplyController") as? LeaveApplyController {
            self.applyVC = apply
            embedChildController(apply, in: applyContainerView)
            apply.updateLeaveBalances(viewModel.leaveCards)
        }
        
        // 5. Embed LeaveHistoryController
        if let history = storyboard?.instantiateViewController(withIdentifier: "LeaveHistoryController") as? LeaveHistoryController {
            self.historyVC = history
            embedChildController(history, in: historyContainerView)
        }
        
        // 6. Embed LeaveApprovesController
        if let approvals = storyboard?.instantiateViewController(withIdentifier: "LeaveApprovesController") as? LeaveApprovesController {
            self.approvalsVC = approvals
            embedChildController(approvals, in: approvalsContainerView)
        }
    }

    private func addContainerView(
        _ container: UIView,
        topAnchor: NSLayoutYAxisAnchor,
        topConstant: CGFloat = 0,
        backgroundColor: UIColor
    ) {
        container.translatesAutoresizingMaskIntoConstraints = false
        container.backgroundColor = backgroundColor
        view.addSubview(container)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: topAnchor, constant: topConstant),
            container.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            container.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            container.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    private func embedChildController(_ child: UIViewController, in container: UIView) {
        addChild(child)
        container.addSubview(child.view)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            child.view.topAnchor.constraint(equalTo: container.topAnchor),
            child.view.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            child.view.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            child.view.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        child.didMove(toParent: self)
    }
    
    // MARK: - ViewModel Binding

    private func bindViewModel() {
        viewModel.onLoadingStateChanged = { [weak self] isLoading in
            guard let self = self else { return }
            if isLoading {
                if !self.viewModel.hasLoadedData && self.segmentLeave.selectedSegmentIndex == 0 {
                    self.showLoadingHUD(message: self.viewModel.loadingMessage)
                }
            } else {
                self.hideLoadingHUD()
            }
        }

        viewModel.onDataUpdated = { [weak self] in
            guard let self = self else { return }
            self.collectionViewCard.reloadData()
            self.applyVC?.updateLeaveBalances(self.viewModel.leaveCards)
            self.historyVC?.updateDefaultApprover(
                name: self.viewModel.approverName,
                imageURL: self.viewModel.approverImageURL
            )
        }

        viewModel.onErrorOccurred = { [weak self] title, message in
            guard let self = self else { return }
            guard self.segmentLeave.selectedSegmentIndex == 0 else { return }
            self.showAlert(title: title, message: message)
        }
    }

    // MARK: - Tab Switching
    
    func switchToTab(index: Int) {
        guard index >= 0 && index < segmentLeave.numberOfSegments else { return }
        segmentLeave.selectedSegmentIndex = index
        updatePageVisibility(selectedIndex: index)
        if index == 0 && isViewLoaded && view.window != nil {
            viewModel.loadLeaveBalances()
        }
    }
    
    private func updatePageVisibility(selectedIndex: Int) {
        switch selectedIndex {
        case 0:
            // Balance tab: show balance cards, hide containers
//            setBalanceViewsHidden(false)
            applyContainerView.isHidden = true
            historyContainerView.isHidden = true
            approvalsContainerView.isHidden = true
            
        case 1:
            // Apply tab: hide balance cards, show apply container
//            setBalanceViewsHidden(true)
            applyContainerView.isHidden = false
            historyContainerView.isHidden = true
            approvalsContainerView.isHidden = true
            view.bringSubviewToFront(applyContainerView)
            applyVC?.updateLeaveBalances(viewModel.leaveCards)
            
        case 2:
            // My Request tab: hide balance cards, show history container with LeaveHistoryController
//            setBalanceViewsHidden(true)
            applyContainerView.isHidden = true
            historyContainerView.isHidden = false
            approvalsContainerView.isHidden = true
            view.bringSubviewToFront(historyContainerView)
            historyVC?.segmentLeave?.selectedSegmentIndex = 2
            historyVC?.refreshHistory(force: true)
            
        case 3:
            // Approvals tab: hide balance cards, show approvals container with LeaveApprovesController
            applyContainerView.isHidden = true
            historyContainerView.isHidden = true
            approvalsContainerView.isHidden = false
            view.bringSubviewToFront(approvalsContainerView)
            
        default:
            break
        }
    }
    
//    private func setBalanceViewsHidden(_ isHidden: Bool) {
//        collectionViewCard.isHidden = isHidden
//        casualView.isHidden = isHidden
//        shortView.isHidden = isHidden
//        earnedView.isHidden = isHidden
//    }
    
    func addNewLeaveToHistory(
        leaveType: String,
        durationText: String,
        appliedDateText: String? = nil,
        reason: String? = nil,
        attachment: LeaveHistoryAttachment? = nil
    ) {
        historyVC?.addHistoryItem(
            leaveType: leaveType,
            durationText: durationText,
            appliedDateText: appliedDateText,
            reason: reason,
            status: .pending,
            attachment: attachment
        )
    }
    
    // MARK: - Actions
    
    @IBAction func segmentLeaveAction(_ sender: Any) {
        let selectedIndex = (sender as? UISegmentedControl)?.selectedSegmentIndex ?? segmentLeave.selectedSegmentIndex
        switchToTab(index: selectedIndex)
    }
}

// MARK: - UICollectionViewDataSource & UICollectionViewDelegateFlowLayout

extension LeaveBalanceController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.numberOfItems()
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let item = viewModel.item(at: indexPath),
      let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LeaveCardCollectionViewCell.reuseIdentifier,
                for: indexPath) as? LeaveCardCollectionViewCell else {return UICollectionViewCell()}
        cell.configure(with: item)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,sizeForItemAt indexPath: IndexPath) -> CGSize {
        let columns: CGFloat = 3
        let spacing: CGFloat = 12
        let totalSpacing = spacing * (columns - 1)
        let availableWidth = max(collectionView.bounds.width - totalSpacing, 0)
        let itemWidth = floor(availableWidth / columns)
        return CGSize(width: itemWidth, height: 85)
    }

    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,
        minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return 10
    }

    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        return 10
    }

    func collectionView(_ collectionView: UICollectionView,layout collectionViewLayout: UICollectionViewLayout,insetForSectionAt section: Int) -> UIEdgeInsets {
        return .zero
    }
}
