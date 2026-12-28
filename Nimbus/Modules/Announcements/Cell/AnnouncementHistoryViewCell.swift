//
//  AnnouncementHistoryViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

class AnnouncementHistoryViewCell: UITableViewCell {

    static let reuseIdentifier = "AnnouncementHistoryViewCell"

    // MARK: - Outlets

    @IBOutlet weak var lblTitle: UILabel!
    @IBOutlet weak var lblDescription: UILabel!
    @IBOutlet weak var lblState: UILabel!
    @IBOutlet weak var lblDate: UILabel!
    @IBOutlet weak var viewMain: UIView!
    
    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        
        viewMain.setCornerRadius(18)
        lblState.setCornerRadius(12.5)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        lblState.layer.cornerRadius = lblState.bounds.height / 2
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    // MARK: - Configuration

    func configure(with item: AnnouncementItem) {
        lblTitle.text = item.title
        lblDescription.text = item.description
        lblDate.text = item.metaText
        lblState.text = item.priority.title
        lblState.textColor = item.priority.textColor
        lblState.backgroundColor = item.priority.backgroundColor
    }
}
