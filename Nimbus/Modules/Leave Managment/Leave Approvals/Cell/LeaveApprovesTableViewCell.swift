//
//  LeaveApprovesTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 30/12/26.
//

import UIKit

class LeaveApprovesTableViewCell: UITableViewCell {

    @IBOutlet weak var lblLeaveType: UILabel!
    @IBOutlet weak var lblLeaveDate: UILabel!
    @IBOutlet weak var lblAppliedDate: UILabel!
    @IBOutlet weak var lblLeaveReason: UILabel!
    @IBOutlet weak var lblLeaveStatus: UILabel!
    @IBOutlet weak var lblAwaiting: UILabel!
    @IBOutlet weak var btnViewDetail: UIButton!
    @IBOutlet weak var btnAttachment: UIButton!
    @IBOutlet weak var btnAccept: UIButton!
    @IBOutlet weak var btnReject: UIButton!
    @IBOutlet weak var approveView: UIView!
    @IBOutlet weak var personIcon: UIImageView!
    @IBOutlet weak var lblEmpName: UILabel!
    @IBOutlet weak var lblEmpDesignation: UILabel! 
    
    

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
}
