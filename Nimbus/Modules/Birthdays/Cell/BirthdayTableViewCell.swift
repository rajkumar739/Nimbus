//
//  BirthdayTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

class BirthdayTableViewCell: UITableViewCell {

    static let reuseIdentifier = "BirthdayTableViewCell"
    
    // MARK: - Outlets
    
    @IBOutlet weak var viewBirthday: UIView!
    @IBOutlet weak var lblName: UILabel!
    @IBOutlet weak var lblDesignation: UILabel!
    @IBOutlet weak var personImage: UIImageView!
    @IBOutlet weak var lblDate: UILabel!
    @IBOutlet weak var btnSend: UIButton!
    
    // MARK: - Properties
    
    private var onSendWishTapped: (() -> Void)?
    
    // MARK: - Lifecycle
    
    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        
        viewBirthday.setCornerRadius(18)
        personImage.setCornerRadius(20)
        personImage.contentMode = .scaleAspectFill
        personImage.clipsToBounds = true
        lblDate.setCornerRadius(12.5)
        lblDate.adjustsFontSizeToFitWidth = true
        lblDate.minimumScaleFactor = 0.8
        btnSend.setCornerRadius(14)
        btnSend.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        btnSend.addTarget(self, action: #selector(handleSendWishTap), for: .touchUpInside)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        personImage.cancelImageLoad()
        personImage.image = nil
        onSendWishTapped = nil
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        personImage.layer.cornerRadius = personImage.bounds.height / 2
        lblDate.layer.cornerRadius = lblDate.bounds.height / 2
        btnSend.layer.cornerRadius = btnSend.bounds.height / 2
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    // MARK: - Configuration
    
    func configure(with person: BirthdayPerson, onSendWish: (() -> Void)?) {
        lblName.text = person.name
        lblDesignation.text = person.designation
        lblDesignation.isHidden = person.designation.isEmpty
        lblDate.text = person.dateText
        onSendWishTapped = onSendWish

        lblDate.isHidden = person.isToday || person.dateText.isEmpty
        btnSend.isHidden = !person.isToday
        btnSend.setTitle(person.hasSentWish ? "Sent" : "Send wish", for: .normal)
        btnSend.isEnabled = !person.hasSentWish
        btnSend.alpha = person.hasSentWish ? 0.7 : 1.0

        let placeholder = makeInitialsImage(
            initials: person.initials,
            backgroundColor: person.avatarTone.backgroundColor
        )
        personImage.setImage(from: person.imageURL, placeholder: placeholder)
    }
    
    // MARK: - Actions
    
    @objc private func handleSendWishTap() {
        onSendWishTapped?()
    }
    
    // MARK: - Helpers
    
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
