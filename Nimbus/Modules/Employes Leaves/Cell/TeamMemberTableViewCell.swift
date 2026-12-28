//
//  TeamMemberTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

class TeamMemberTableViewCell: UITableViewCell {

    static let reuseIdentifier = "TeamMemberTableViewCell"
    
    @IBOutlet weak var personImage: UIImageView!
    @IBOutlet weak var lblCasuaStatus: UILabel!
    @IBOutlet weak var lblCasualLeave: UILabel!
    @IBOutlet weak var lblDesignation: UILabel!
    @IBOutlet weak var lblDate: UILabel!
    @IBOutlet weak var viewMain: UIView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        
        viewMain.setCornerRadius(18)
        personImage.setCornerRadius(20)
        lblCasuaStatus.setCornerRadius(12.5)
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        personImage.layer.cornerRadius = personImage.bounds.height / 2
        lblCasuaStatus.layer.cornerRadius = lblCasuaStatus.bounds.height / 2
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    func configure(with entry: TeamLeaveEntry) {
        lblCasualLeave.text = entry.employeeName
        lblDesignation.text = entry.departmentRole
        lblDate.text = entry.dateRangeText
        lblCasuaStatus.text = entry.leaveType
        personImage.image = makeInitialsImage(
            initials: entry.initials,
            backgroundColor: entry.avatarTone.backgroundColor
        )
    }
    
    private func makeInitialsImage(initials: String, backgroundColor: UIColor) -> UIImage {
        let size = CGSize(width: 40, height: 40)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            backgroundColor.setFill()
            context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))
            
            let attributes: [NSAttributedString.Key: Any] = [
                .font: AppFonts.subheadlineBold,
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
}
