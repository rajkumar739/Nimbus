//
//  HoildayTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

class HoildayTableViewCell: UITableViewCell {

    static let reuseIdentifier = "HoildayTableViewCell"
    
    // MARK: - Outlets
    
    @IBOutlet weak var viewCard: UIView!
    @IBOutlet weak var lblHolidayTitle: UILabel!
    @IBOutlet weak var lblHolidayDate: UILabel!
    @IBOutlet weak var lblHolidayType: UILabel!
    
    // MARK: - Lifecycle
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        lblHolidayType.layer.cornerRadius = lblHolidayType.bounds.height / 2
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        
        viewCard.backgroundColor = AppColors.cardSurface
        viewCard.setCornerRadius(18)
        
        lblHolidayTitle.font = AppFonts.cardTitle
        lblHolidayTitle.textColor = AppColors.textPrimary
        
        lblHolidayDate.font = AppFonts.subheadline
        lblHolidayDate.textColor = AppColors.textSecondary
        
        lblHolidayType.font = AppFonts.captionSemiBold
        lblHolidayType.textColor = AppColors.amberText
        lblHolidayType.backgroundColor = AppColors.amberBackground
        lblHolidayType.textAlignment = .center
        lblHolidayType.setCornerRadius(13)
    }
    
    // MARK: - Configuration
    
    func configure(with holiday: HolidayCalendarItem) {
        lblHolidayTitle.text = holiday.name
        lblHolidayDate.text = holiday.dateText
        
        if holiday.isStateHoliday {
            lblHolidayType.text = "State"
            lblHolidayType.isHidden = false
        } else {
            lblHolidayType.isHidden = true
        }
    }
}
