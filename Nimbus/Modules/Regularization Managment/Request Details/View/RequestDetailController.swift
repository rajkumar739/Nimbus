//
//  RequestDetailController.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import UIKit

class RequestDetailController: UIViewController {
    
    // MARK: - Outlets
    
    @IBOutlet weak var viewNavigation: CommonNavigationBar!
    @IBOutlet weak var viewApproved: UIView!
    
    @IBOutlet weak var lblRequester: UILabel!
    @IBOutlet weak var lblStatus: UILabel!
    @IBOutlet weak var lblRequestedTime: UILabel!
    @IBOutlet weak var lblRecoredTime: UILabel!
    @IBOutlet weak var lblReason: UILabel!
    
    @IBOutlet weak var viewApprovalChain: UIView!
    @IBOutlet weak var viewTeamLead: UIView!
    @IBOutlet weak var imageTeamLead: UIImageView!
    @IBOutlet weak var lblTeamLeadTitle: UILabel!
    @IBOutlet weak var lblTeamLeadSubtitle: UILabel!
    @IBOutlet weak var lblLine1: UILabel!
    
    @IBOutlet weak var viewManager: UIView!
    @IBOutlet weak var imageManager: UIImageView!
    @IBOutlet weak var lblManagerTitle: UILabel!
    @IBOutlet weak var lblManagerSubtitle: UILabel!
    @IBOutlet weak var lblLine2: UILabel!
    
    @IBOutlet weak var viewHR: UIView!
    @IBOutlet weak var imageHR: UIImageView!
    @IBOutlet weak var lblHRTitle: UILabel!
    @IBOutlet weak var lblHRSubtitle: UILabel!
    @IBOutlet weak var lblLine3: UILabel!
    
    @IBOutlet weak var viewCEO: UIView!
    @IBOutlet weak var imageCEO: UIImageView!
    @IBOutlet weak var lblCEOTitle: UILabel!
    @IBOutlet weak var lblCEOSubtitle: UILabel!
    
    // MARK: - Properties
    
    var viewModel: RequestDetailViewModelProtocol = RequestDetailViewModel()
    private lazy var stepNumberLabels: [UIView: UILabel] = [:]
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        viewNavigation.backgroundColor = .clear
        setupNavigationBar()
        setupStyling()
        bindViewModel()
        viewModel.loadDetails()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        lblStatus?.setCornerRadius((lblStatus?.bounds.height ?? 25) / 2)
    }
    
    // MARK: - Setup
    
    private func setupNavigationBar() {
        if let viewNavigation = viewNavigation {
            viewNavigation.configure(
                title: viewModel.screenTitle,
                titleAlignment: .left,
                leftSystemIcon: "chevron.left",
                onLeftTap: { [weak self] in
                    self?.handleBackAction()
                }
            )
        } else {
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
    }
    
    private func setupStyling() {
        [viewApproved, viewApprovalChain].forEach { card in
            card?.backgroundColor = AppColors.background
            card?.setCornerRadius(16)
            card?.setBorder(width: 1, color: AppColors.border)
        }
        
        [viewTeamLead, viewManager, viewHR, viewCEO].forEach { circle in
            circle?.setCornerRadius(10)
        }
    }
    
    private func bindViewModel() {
        viewModel.onDataUpdated = { [weak self] in
            self?.refreshUI()
        }
    }
    
    // MARK: - UI Updates
    
    private func refreshUI() {
        guard let item = viewModel.detailItem else { return }
        
        lblRequester?.text = item.requesterTitle
        lblStatus?.text = item.status.rawValue
        lblRecoredTime?.text = item.recordedTimeText
        lblRequestedTime?.text = item.requestedTimeText
        lblReason?.text = item.reasonDisplayText
        
        applyStatusBadgeStyle(for: item.status)
        
        let stepViews: [(UIView?, UIImageView?, UILabel?, UILabel?)] = [
            (viewTeamLead, imageTeamLead, lblTeamLeadTitle, lblTeamLeadSubtitle),
            (viewManager, imageManager, lblManagerTitle, lblManagerSubtitle),
            (viewHR, imageHR, lblHRTitle, lblHRSubtitle),
            (viewCEO, imageCEO, lblCEOTitle, lblCEOSubtitle)
        ]
        
        for (index, views) in stepViews.enumerated() where index < item.steps.count {
            let step = item.steps[index]
            views.2?.text = step.title
            views.3?.text = step.subtitle
            applyStepState(step.state, stepNumber: step.stepNumber, containerView: views.0, imageView: views.1)
        }
        
        let lines = [lblLine1, lblLine2, lblLine3]
        for (index, line) in lines.enumerated() where index < item.steps.count {
            line?.backgroundColor = item.steps[index].state == .completed
                ? AppColors.approvedGreen
                : AppColors.border
        }
    }
    
    private func applyStatusBadgeStyle(for status: RegularizationStatus) {
        switch status {
        case .pending:
            lblStatus?.backgroundColor = AppColors.amberBackground
            lblStatus?.textColor = AppColors.amberText
        case .approved:
            lblStatus?.backgroundColor = AppColors.approveBackground
            lblStatus?.textColor = AppColors.approvedGreen
        case .rejected:
            lblStatus?.backgroundColor = AppColors.highBackground
            lblStatus?.textColor = AppColors.highText
        }
    }
    
    private func applyStepState(
        _ state: ApprovalStepState,
        stepNumber: String,
        containerView: UIView?,
        imageView: UIImageView?
    ) {
        let numberLabel = containerView.map { stepLabel(in: $0) }
        numberLabel?.text = stepNumber
        
        switch state {
        case .completed:
            containerView?.backgroundColor = AppColors.approvedGreen
            imageView?.isHidden = false
            imageView?.image = UIImage(named: "check_icon")
            imageView?.tintColor = AppColors.textOnPrimary
            numberLabel?.isHidden = true
        case .current:
            containerView?.backgroundColor = AppColors.royalBlue
            imageView?.isHidden = true
            numberLabel?.isHidden = false
            numberLabel?.textColor = AppColors.textOnPrimary
        case .upcoming:
            containerView?.backgroundColor = AppColors.surfaceSecondary
            imageView?.isHidden = true
            numberLabel?.isHidden = false
            numberLabel?.textColor = AppColors.textPrimary
        case .rejected:
            containerView?.backgroundColor = AppColors.highText
            imageView?.isHidden = false
            imageView?.image = UIImage(named: "delete")
            imageView?.tintColor = AppColors.textOnPrimary
            numberLabel?.isHidden = true
        }
    }
    
    private func stepLabel(in containerView: UIView) -> UILabel {
        if let existing = stepNumberLabels[containerView] {
            return existing
        }
        let label = UILabel()
        label.font = AppFonts.captionSemiBold
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: containerView.centerYAnchor)
        ])
        stepNumberLabels[containerView] = label
        return label
    }
    
    // MARK: - Actions
    
    private func handleBackAction() {
        if let navigationController = navigationController, navigationController.viewControllers.count > 1 {
            navigationController.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }
}
