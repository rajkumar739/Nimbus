//
//  ProfileDocumentTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 02/12/26.
//

import UIKit

class ProfileDocumentTableViewCell: UITableViewCell {

    static let reuseIdentifier = "ProfileDocumentTableViewCell"
    
    // MARK: - Outlets
    
    @IBOutlet weak var viewDocument: UIView!
    @IBOutlet weak var lblDocState: UILabel!
    @IBOutlet weak var lblExtension: UILabel!
    @IBOutlet weak var lblDocumentNam: UILabel!
    @IBOutlet weak var btnReplace: UIButton!
    @IBOutlet weak var btnPreview: UIButton!
    @IBOutlet weak var iconImageView: UIImageView! 
    
    // MARK: - Callbacks
    
    var onPreviewTapped: (() -> Void)?
    var onReplaceTapped: (() -> Void)?
    
    // MARK: - Lifecycle
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        if !viewDocument.bounds.isEmpty {
            viewDocument.layer.shadowPath = UIBezierPath(
                roundedRect: viewDocument.bounds,
                cornerRadius: 16
            ).cgPath
        }
//        lblDocState.setCornerRadius(lblDocState.bounds.height / 2)
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        clipsToBounds = false
        contentView.clipsToBounds = false
        
        viewDocument.backgroundColor = AppColors.background
        viewDocument.layer.cornerRadius = 16
        viewDocument.layer.borderWidth = 0
        viewDocument.layer.borderColor = nil
        viewDocument.addShadow(
            color: .black,
            opacity: 0.07,
            offset: CGSize(width: 0, height: 2),
            radius: 7
        )
        
        btnPreview.setCornerRadius(10)
        btnPreview.setBorder(width: 1, color: AppColors.border)
        btnPreview.addTarget(self, action: #selector(handlePreviewTap), for: .touchUpInside)
        
        btnReplace.setCornerRadius(10)
        btnReplace.backgroundColor = AppColors.background
        btnReplace.setBorder(width: 1, color: AppColors.border)
        btnReplace.addTarget(self, action: #selector(handleReplaceTap), for: .touchUpInside)
    }
    
    // MARK: - Configuration
    
    func configure(with document: ProfileDocumentItem) {
        lblDocumentNam.text = document.title
        lblExtension.text = document.subtitle
        iconImageView.image = UIImage(named: document.image)
//        lblDocState.text = document.status.title
//        lblDocState.textColor = document.status.textColor
//        lblDocState.backgroundColor = document.status.backgroundColor
    }
    
    // MARK: - Actions
    
    @objc private func handlePreviewTap() {
        onPreviewTapped?()
    }
    
    @objc private func handleReplaceTap() {
        onReplaceTapped?()
    }
}
