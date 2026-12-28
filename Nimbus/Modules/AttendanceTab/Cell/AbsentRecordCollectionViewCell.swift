//
//  AbsentRecordCollectionViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 27/11/26.
//

import UIKit

class AbsentRecordCollectionViewCell: UICollectionViewCell {
 
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var absentView: UIView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        absentView.layer.cornerRadius = 12
//        absentView.layer.borderWidth = 1
//        absentView.layer.borderColor = UIColor.systemGray5.cgColor
        absentView.clipsToBounds = true
    }
}
