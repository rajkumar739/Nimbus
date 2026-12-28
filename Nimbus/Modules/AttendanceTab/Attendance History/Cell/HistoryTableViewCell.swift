//
//  HistoryTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 28/11/26.
//

import UIKit

class HistoryTableViewCell: UITableViewCell {

    // MARK: - Outlets
    @IBOutlet weak var lblDate: UILabel!
    @IBOutlet weak var lblTotalTime: UILabel!
    @IBOutlet weak var lblStatusAtt: UILabel!
    @IBOutlet weak var viewHistroy: UIView!
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

    // MARK: - UI Setup
    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        
        // Card container styling
        viewHistroy.layer.cornerRadius = 16
        viewHistroy.clipsToBounds = true
        
        // Status badge styling
        lblStatusAtt.textAlignment = .center
        lblStatusAtt.layer.cornerRadius = 14
        lblStatusAtt.clipsToBounds = true
            }
    
    // MARK: - Configuration
    func configure(with item: AttendanceHistoryItem) {
        if item.isRegularized {
            let fullText = NSMutableAttributedString(
                string: item.date + " ",
                attributes: [
                    .font: UIFont(name: "Inter-Bold", size: 16) ?? UIFont.systemFont(ofSize: 16, weight: .bold),
                    .foregroundColor: UIColor(named: "primary_text") ?? UIColor.label
                ]
            )
            let rBadge = NSAttributedString(
                string: "R",
                attributes: [
                    .font: UIFont(name: "Inter-Bold", size: 14) ?? UIFont.systemFont(ofSize: 14, weight: .bold),
                    .foregroundColor: UIColor(named: "royal_blue") ?? UIColor(red: 0.31, green: 0.28, blue: 0.90, alpha: 1.0)
                ]
            )
            fullText.append(rBadge)
            lblDate.attributedText = fullText
        } else {
            lblDate.attributedText = nil
            lblDate.text = item.date
        }
        
        lblTotalTime.text = item.timeRange
        lblStatusAtt.text = item.statusText
        lblStatusAtt.textColor = item.status.textColor
        lblStatusAtt.backgroundColor = item.status.backgroundColor
    }
}

