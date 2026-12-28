//
//  FamilyDetailTableViewCell.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import UIKit

class FamilyDetailTableViewCell: UITableViewCell {

    // MARK: - Constants

    static let reuseIdentifier = "FamilyDetailTableViewCell"

    // MARK: - Outlets

    @IBOutlet weak var txtFieldNoimneNam: UITextField!
    @IBOutlet weak var txtFieldDOB: UITextField!
    @IBOutlet weak var txtFieldAddress: UITextField!
    @IBOutlet weak var txtFieldRelation: UITextField!
    @IBOutlet weak var txtFieldPFNominee: UITextField!
    @IBOutlet weak var txtFieldDepedent: UITextField!
    @IBOutlet weak var txtFieldResidingWith: UITextField!
    @IBOutlet weak var familyDetails: UIView!

    private var allTextFields: [UITextField?] {
        [
            txtFieldNoimneNam,
            txtFieldDOB,
            txtFieldAddress,
            txtFieldRelation,
            txtFieldPFNominee,
            txtFieldDepedent,
            txtFieldResidingWith
        ]
    }

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        resetTextFields()
    }

    // MARK: - Setup

    private func setupUI() {
        selectionStyle = .none
//        backgroundColor = .clear
//        contentView.backgroundColor = .clear

        // Avoid styling the table view if `familyDetails` is mistakenly connected to it in Storyboard.
        familyDetails.backgroundColor = .white
        familyDetails.setCornerRadius(16)
        familyDetails.addShadow()
    

        allTextFields.forEach { textField in
            guard let textField = textField else { return }
            configureReadOnlyTextField(textField)
        }
        resetTextFields()
    }

    private func configureReadOnlyTextField(_ textField: UITextField) {
        textField.delegate = self
        textField.isUserInteractionEnabled = false
        textField.tintColor = .clear
        textField.inputView = UIView()
        textField.borderStyle = .none
        textField.backgroundColor = AppColors.surface
        textField.textColor = AppColors.textPrimary
        textField.font = AppFonts.subheadlineMedium
        textField.setCornerRadius(12)
        textField.setBorder(width: 1, color: AppColors.border)
        textField.setLeftPaddingPoints(12)
        textField.setRightPaddingPoints(12)
    }

    private func resetTextFields() {
        let placeholder = FamilyDetailViewModel.Constants.emptyPlaceholder
        allTextFields.forEach { $0?.text = placeholder }
    }

    // MARK: - Configuration

    func configure(with detail: FamilyDetailDisplayModel) {
        txtFieldNoimneNam?.text = detail.nomineeName
        txtFieldDOB?.text = detail.dob
        txtFieldAddress?.text = detail.address
        txtFieldRelation?.text = detail.relationTo
        txtFieldPFNominee?.text = detail.pfNominee
        txtFieldDepedent?.text = detail.isDependent
        txtFieldResidingWith?.text = detail.residingWith
    }
}

// MARK: - UITextFieldDelegate

extension FamilyDetailTableViewCell: UITextFieldDelegate {

    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return false
    }
}
