//
//  LeaveViewController.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

public final class LeaveViewController: UIViewController {
    
    // MARK: - Properties
    
    private let scrollView = UIScrollView()
    private let mainStackView = UIStackView()
    
    private struct LeaveBalance {
        let type: String
        let available: Int
        let total: Int
        let color: UIColor
        let bgColor: UIColor
    }
    
    private let balances: [LeaveBalance] = [
        LeaveBalance(type: "Casual Leave", available: 8, total: 12, color: UIColor(hex: "#0D9488"), bgColor: UIColor(hex: "#E6FAF5")),
        LeaveBalance(type: "Sick Leave", available: 5, total: 7, color: UIColor(hex: "#4F46E5"), bgColor: UIColor(hex: "#EEF2FF")),
        LeaveBalance(type: "Earned Leave", available: 12, total: 15, color: UIColor(hex: "#D97706"), bgColor: UIColor(hex: "#FEF3C7"))
    ]
    
    private struct LeaveRequest {
        let title: String
        let dates: String
        let duration: String
        let status: String
        let statusColor: UIColor
        let statusBgColor: UIColor
    }
    
    private let requests: [LeaveRequest] = [
        LeaveRequest(
            title: "Casual Leave · Family Event",
            dates: "12 Dec – 14 Dec 2026",
            duration: "3 days",
            status: "Pending",
            statusColor: UIColor(hex: "#D97706"),
            statusBgColor: UIColor(hex: "#FEF3C7")
        ),
        LeaveRequest(
            title: "Sick Leave · Dental Checkup",
            dates: "18 Nov 2026",
            duration: "1 day",
            status: "Approved",
            statusColor: UIColor(hex: "#15803D"),
            statusBgColor: UIColor(hex: "#DCFCE7")
        ),
        LeaveRequest(
            title: "Privilege Leave · Annual Trip",
            dates: "02 Oct – 06 Oct 2026",
            duration: "5 days",
            status: "Approved",
            statusColor: UIColor(hex: "#15803D"),
            statusBgColor: UIColor(hex: "#DCFCE7")
        )
    ]
    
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
        
        buildHeaderSection()
        buildBalanceCards()
        buildApplyButton()
        buildRecentRequestsSection()
    }
    
    private func buildHeaderSection() {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 4
        
        let titleLabel = UILabel()
        titleLabel.text = "Leave Management"
        titleLabel.font = AppFonts.custom(.bold, size: 24)
        titleLabel.textColor = AppColors.textPrimary
        
        let subtitleLabel = UILabel()
        subtitleLabel.text = "Track your balances, requests & holidays"
        subtitleLabel.font = AppFonts.custom(.regular, size: 14)
        subtitleLabel.textColor = AppColors.textSecondary
        
        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(subtitleLabel)
        mainStackView.addArrangedSubview(container)
    }
    
    private func buildBalanceCards() {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 10
        
        for item in balances {
            let card = UIView()
            card.backgroundColor = item.bgColor
            card.layer.cornerRadius = 14
            card.layer.masksToBounds = true
            
            let countLabel = UILabel()
            countLabel.translatesAutoresizingMaskIntoConstraints = false
            countLabel.text = "\(item.available)"
            countLabel.font = AppFonts.custom(.bold, size: 26)
            countLabel.textColor = item.color
            
            let totalLabel = UILabel()
            totalLabel.translatesAutoresizingMaskIntoConstraints = false
            totalLabel.text = "/ \(item.total)"
            totalLabel.font = AppFonts.custom(.medium, size: 13)
            totalLabel.textColor = item.color.withAlphaComponent(0.7)
            
            let numbersRow = UIStackView(arrangedSubviews: [countLabel, totalLabel])
            numbersRow.translatesAutoresizingMaskIntoConstraints = false
            numbersRow.axis = .horizontal
            numbersRow.alignment = .firstBaseline
            numbersRow.spacing = 4
            
            let typeLabel = UILabel()
            typeLabel.translatesAutoresizingMaskIntoConstraints = false
            typeLabel.text = item.type
            typeLabel.font = AppFonts.custom(.semiBold, size: 12)
            typeLabel.textColor = item.color
            typeLabel.numberOfLines = 2
            
            card.addSubview(numbersRow)
            card.addSubview(typeLabel)
            
            NSLayoutConstraint.activate([
                numbersRow.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
                numbersRow.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
                numbersRow.trailingAnchor.constraint(lessThanOrEqualTo: card.trailingAnchor, constant: -12),
                
                typeLabel.topAnchor.constraint(equalTo: numbersRow.bottomAnchor, constant: 8),
                typeLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
                typeLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
                typeLabel.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
            ])
            
            stack.addArrangedSubview(card)
        }
        
        mainStackView.addArrangedSubview(stack)
    }
    
    private func buildApplyButton() {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle("Apply for Leave", for: .normal)
        button.titleLabel?.font = AppFonts.custom(.bold, size: 16)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = AppColors.royalBlue
        button.layer.cornerRadius = 14
        button.layer.masksToBounds = true
        button.heightAnchor.constraint(equalToConstant: 50).isActive = true
        button.addTarget(self, action: #selector(btnApplyTapped), for: .touchUpInside)
        
        mainStackView.addArrangedSubview(button)
    }
    
    private func buildRecentRequestsSection() {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 12
        
        let sectionTitle = UILabel()
        sectionTitle.text = "Recent Applications"
        sectionTitle.font = AppFonts.custom(.bold, size: 18)
        sectionTitle.textColor = AppColors.textPrimary
        container.addArrangedSubview(sectionTitle)
        
        for req in requests {
            let card = UIView()
            card.backgroundColor = AppColors.surface
            card.layer.cornerRadius = 14
            card.layer.borderWidth = 1
            card.layer.borderColor = UIColor(white: 0.92, alpha: 1.0).cgColor
            card.layer.masksToBounds = true
            
            let titleLabel = UILabel()
            titleLabel.translatesAutoresizingMaskIntoConstraints = false
            titleLabel.text = req.title
            titleLabel.font = AppFonts.custom(.semiBold, size: 14)
            titleLabel.textColor = AppColors.textPrimary
            
            let datesLabel = UILabel()
            datesLabel.translatesAutoresizingMaskIntoConstraints = false
            datesLabel.text = "\(req.dates) · \(req.duration)"
            datesLabel.font = AppFonts.custom(.regular, size: 12)
            datesLabel.textColor = AppColors.textSecondary
            
            let statusBadge = UILabel()
            statusBadge.translatesAutoresizingMaskIntoConstraints = false
            statusBadge.text = " \(req.status) "
            statusBadge.font = AppFonts.custom(.bold, size: 11)
            statusBadge.textColor = req.statusColor
            statusBadge.backgroundColor = req.statusBgColor
            statusBadge.layer.cornerRadius = 6
            statusBadge.layer.masksToBounds = true
            
            card.addSubview(titleLabel)
            card.addSubview(datesLabel)
            card.addSubview(statusBadge)
            
            NSLayoutConstraint.activate([
                titleLabel.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
                titleLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusBadge.leadingAnchor, constant: -8),
                
                statusBadge.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
                statusBadge.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
                statusBadge.heightAnchor.constraint(equalToConstant: 22),
                
                datesLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6),
                datesLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                datesLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
                datesLabel.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
            ])
            
            container.addArrangedSubview(card)
        }
        
        mainStackView.addArrangedSubview(container)
    }
    
    // MARK: - Actions
    
    @objc private func btnApplyTapped() {
        let alert = UIAlertController(title: "Apply Leave", message: "Select leave type and dates to submit a new leave request.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel))
        present(alert, animated: true)
    }
}
