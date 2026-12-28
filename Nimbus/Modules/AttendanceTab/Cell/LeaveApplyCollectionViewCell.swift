//
//  LeaveApplyCollectionViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 27/11/26.
//

import UIKit

class LeaveApplyCollectionViewCell: UICollectionViewCell {
    @IBOutlet weak var mainView: UIView!
    @IBOutlet weak var iconApply: UIImageView!
    @IBOutlet weak var titleApply: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        mainView.layer.cornerRadius = 12
//        mainView.layer.borderWidth = 1
//        mainView.layer.borderColor = UIColor.systemGray5.cgColor
        mainView.clipsToBounds = true
    }
}
