//
//  LeaveHistoryTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 30/11/26.
//

import UIKit

// MARK: - Leave History Item & Status

enum LeaveHistoryStatus {
    case pending
    case approved
    case rejected
    
    var title: String {
        switch self {
        case .pending: return "Pending"
        case .approved: return "Approved"
        case .rejected: return "Rejected"
        }
    }
    
    var textColor: UIColor {
        switch self {
        case .pending:
            return UIColor(named: "amber_text") ?? UIColor(hex: "#D97706")
        case .approved:
            return UIColor(named: "approved") ?? UIColor(hex: "#15803D")
        case .rejected:
            return UIColor(hex: "#EF4444")
        }
    }
    
    var backgroundColor: UIColor {
        switch self {
        case .pending:
            return UIColor(named: "amber_background") ?? UIColor(hex: "#FEF3C7")
        case .approved:
            return UIColor(named: "approve_background") ?? UIColor(hex: "#DCFCE7")
        case .rejected:
            return UIColor(hex: "#FEE2E2")
        }
    }
}

struct LeaveHistoryItem {
    let leaveType: String
    let durationText: String
    let status: LeaveHistoryStatus
}

// MARK: - LeaveHistoryTableViewCell

class LeaveHistoryTableViewCell: UITableViewCell {

    @IBOutlet weak var lblLeaveType: UILabel!
    @IBOutlet weak var lblFromDate: UILabel!
    @IBOutlet weak var viewForHistory: UIView!
    @IBOutlet weak var lblStatus: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        lblStatus.layer.cornerRadius = lblStatus.bounds.height / 2
    }
    
    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        
        viewForHistory.layer.cornerRadius = 16
        viewForHistory.layer.masksToBounds = true
        viewForHistory.layer.borderWidth = 1
        viewForHistory.layer.borderColor = AppColors.border.cgColor
        
        lblStatus.layer.cornerRadius = 14
        lblStatus.clipsToBounds = true
        lblStatus.textAlignment = .center
        lblStatus.font = AppFonts.custom(.semiBold, size: 12)
        
        lblLeaveType.textColor = AppColors.textPrimary
        lblLeaveType.font = AppFonts.custom(.bold, size: 16)
        
        lblFromDate.textColor = AppColors.textSecondary
        lblFromDate.font = AppFonts.custom(.regular, size: 13)
    }
    
    func configure(with item: LeaveHistoryItem) {
        lblLeaveType.text = item.leaveType
        lblFromDate.text = item.durationText
        lblStatus.text = item.status.title
        lblStatus.textColor = item.status.textColor
        lblStatus.backgroundColor = item.status.backgroundColor
    }
}
