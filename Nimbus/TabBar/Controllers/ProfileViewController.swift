//
//  ProfileViewController.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

public final class ProfileViewController: UIViewController {
    
    // MARK: - Properties
    
    private let scrollView = UIScrollView()
    private let mainStackView = UIStackView()
    
    // MARK: - Lifecycle
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        view.backgroundColor = AppColors.background
        
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        view.addSubview(scrollView)
        
        mainStackView.translatesAutoresizingMaskIntoConstraints = false
        mainStackView.axis = .vertical
        mainStackView.spacing = 20
        mainStackView.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 24, right: 16)
        mainStackView.isLayoutMarginsRelativeArrangement = true
        scrollView.addSubview(mainStackView)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            
            mainStackView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            mainStackView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            mainStackView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            mainStackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            mainStackView.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])
        
        buildProfileHeaderCard()
        buildEmployeeInfoSection()
        buildQuickActions()
    }
    
    private func buildProfileHeaderCard() {
        let card = UIView()
        card.backgroundColor = AppColors.royalBlue
        card.layer.cornerRadius = 20
        card.layer.masksToBounds = true
        
        // Avatar circle
        let avatarView = UIView()
        avatarView.translatesAutoresizingMaskIntoConstraints = false
        avatarView.backgroundColor = UIColor.white.withAlphaComponent(0.2)
        avatarView.layer.cornerRadius = 32
        avatarView.layer.masksToBounds = true
        
        let avatarIcon = UIImageView(image: UIImage(systemName: "person.fill"))
        avatarIcon.translatesAutoresizingMaskIntoConstraints = false
        avatarIcon.tintColor = .white
        avatarIcon.contentMode = .scaleAspectFit
        avatarView.addSubview(avatarIcon)
        
        // Info Stack
        let nameLabel = UILabel()
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.text = "Rohan Sharma"
        nameLabel.font = AppFonts.custom(.bold, size: 20)
        nameLabel.textColor = .white
        
        let roleLabel = UILabel()
        roleLabel.translatesAutoresizingMaskIntoConstraints = false
        roleLabel.text = "Senior iOS Developer"
        roleLabel.font = AppFonts.custom(.medium, size: 14)
        roleLabel.textColor = UIColor.white.withAlphaComponent(0.85)
        
        let deptLabel = UILabel()
        deptLabel.translatesAutoresizingMaskIntoConstraints = false
        deptLabel.text = "Engineering · EMP-2049"
        deptLabel.font = AppFonts.custom(.regular, size: 12)
        deptLabel.textColor = UIColor.white.withAlphaComponent(0.7)
        
        card.addSubview(avatarView)
        card.addSubview(nameLabel)
        card.addSubview(roleLabel)
        card.addSubview(deptLabel)
        
        NSLayoutConstraint.activate([
            avatarView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            avatarView.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: 64),
            avatarView.heightAnchor.constraint(equalToConstant: 64),
            
            avatarIcon.centerXAnchor.constraint(equalTo: avatarView.centerXAnchor),
            avatarIcon.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor),
            avatarIcon.widthAnchor.constraint(equalToConstant: 32),
            avatarIcon.heightAnchor.constraint(equalToConstant: 32),
            
            nameLabel.topAnchor.constraint(equalTo: card.topAnchor, constant: 20),
            nameLabel.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor, constant: 16),
            nameLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            
            roleLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
            roleLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            roleLabel.trailingAnchor.constraint(equalTo: nameLabel.trailingAnchor),
            
            deptLabel.topAnchor.constraint(equalTo: roleLabel.bottomAnchor, constant: 4),
            deptLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            deptLabel.trailingAnchor.constraint(equalTo: nameLabel.trailingAnchor),
            deptLabel.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20)
        ])
        
        mainStackView.addArrangedSubview(card)
    }
    
    private func buildEmployeeInfoSection() {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 12
        
        let sectionTitle = UILabel()
        sectionTitle.text = "Employment Details"
        sectionTitle.font = AppFonts.custom(.bold, size: 18)
        sectionTitle.textColor = AppColors.textPrimary
        container.addArrangedSubview(sectionTitle)
        
        let card = UIView()
        card.backgroundColor = AppColors.surface
        card.layer.cornerRadius = 16
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(white: 0.92, alpha: 1.0).cgColor
        card.layer.masksToBounds = true
        
        let details: [(label: String, val: String)] = [
            ("Email Address", "rohan.sharma@nimbus.com"),
            ("Phone Number", "+91 98765 43210"),
            ("Work Location", "Nimbus Campus · Tech Park, Bay 4"),
            ("Date of Joining", "15 March 2024"),
            ("Employment Type", "Full Time · On-Site / Hybrid")
        ]
        
        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 14
        card.addSubview(stack)
        
        for item in details {
            let row = UIStackView()
            row.axis = .vertical
            row.spacing = 2
            
            let title = UILabel()
            title.text = item.label
            title.font = AppFonts.custom(.medium, size: 12)
            title.textColor = AppColors.textSecondary
            
            let value = UILabel()
            value.text = item.val
            value.font = AppFonts.custom(.semiBold, size: 14)
            value.textColor = AppColors.textPrimary
            
            row.addArrangedSubview(title)
            row.addArrangedSubview(value)
            stack.addArrangedSubview(row)
        }
        
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16)
        ])
        
        container.addArrangedSubview(card)
        mainStackView.addArrangedSubview(container)
    }
    
    private func buildQuickActions() {
        let signOutButton = UIButton(type: .system)
        signOutButton.translatesAutoresizingMaskIntoConstraints = false
        signOutButton.setTitle("Sign Out", for: .normal)
        signOutButton.titleLabel?.font = AppFonts.custom(.bold, size: 15)
        signOutButton.setTitleColor(UIColor(red: 0.85, green: 0.20, blue: 0.20, alpha: 1.0), for: .normal)
        signOutButton.backgroundColor = UIColor(red: 1.0, green: 0.92, blue: 0.92, alpha: 1.0)
        signOutButton.layer.cornerRadius = 14
        signOutButton.layer.masksToBounds = true
        signOutButton.heightAnchor.constraint(equalToConstant: 48).isActive = true
        signOutButton.addTarget(self, action: #selector(btnSignOutTapped), for: .touchUpInside)
        
        mainStackView.addArrangedSubview(signOutButton)
    }
    
    // MARK: - Actions
    
    @objc private func btnSignOutTapped() {
        let alert = UIAlertController(title: "Sign Out", message: "Are you sure you want to sign out?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Sign Out", style: .destructive) { _ in
            print("Sign out confirmed")
        })
        present(alert, animated: true)
    }
}
