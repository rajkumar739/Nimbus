//
//  HolidaysViewController.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

public final class HolidaysViewController: UIViewController {
    
    // MARK: - Properties
    
    private let scrollView = UIScrollView()
    private let mainStackView = UIStackView()
    
    private struct Holiday {
        let name: String
        let dateString: String
        let dayOfWeek: String
        let type: String
        let isMandatory: Bool
    }
    
    private let holidays: [Holiday] = [
        Holiday(name: "Christmas Day", dateString: "25 Dec 2026", dayOfWeek: "Friday", type: "Mandatory Holiday", isMandatory: true),
        Holiday(name: "New Year's Day", dateString: "01 Jan 2027", dayOfWeek: "Friday", type: "Mandatory Holiday", isMandatory: true),
        Holiday(name: "Pongal / Makar Sankranti", dateString: "14 Jan 2027", dayOfWeek: "Thursday", type: "Regional Holiday", isMandatory: false),
        Holiday(name: "Republic Day", dateString: "26 Jan 2027", dayOfWeek: "Tuesday", type: "National Holiday", isMandatory: true),
        Holiday(name: "Holi Festival", dateString: "04 Mar 2027", dayOfWeek: "Wednesday", type: "Public Holiday", isMandatory: true),
        Holiday(name: "Good Friday", dateString: "02 Apr 2027", dayOfWeek: "Friday", type: "Public Holiday", isMandatory: true),
        Holiday(name: "Eid-ul-Fitr", dateString: "13 May 2027", dayOfWeek: "Thursday", type: "Public Holiday", isMandatory: true),
        Holiday(name: "Independence Day", dateString: "15 Aug 2027", dayOfWeek: "Sunday", type: "National Holiday", isMandatory: true),
        Holiday(name: "Gandhi Jayanti", dateString: "02 Oct 2027", dayOfWeek: "Saturday", type: "National Holiday", isMandatory: true),
        Holiday(name: "Diwali", dateString: "08 Nov 2027", dayOfWeek: "Monday", type: "Mandatory Holiday", isMandatory: true)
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
        buildNextHolidayCard()
        buildHolidaysList()
    }
    
    private func buildHeaderSection() {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 4
        
        let titleLabel = UILabel()
        titleLabel.text = "Company Holidays"
        titleLabel.font = AppFonts.custom(.bold, size: 24)
        titleLabel.textColor = AppColors.textPrimary
        
        let subtitleLabel = UILabel()
        subtitleLabel.text = "Official calendar & upcoming observed holidays"
        subtitleLabel.font = AppFonts.custom(.regular, size: 14)
        subtitleLabel.textColor = AppColors.textSecondary
        
        container.addArrangedSubview(titleLabel)
        container.addArrangedSubview(subtitleLabel)
        mainStackView.addArrangedSubview(container)
    }
    
    private func buildNextHolidayCard() {
        let banner = UIView()
        banner.backgroundColor = UIColor(named: "teal_tint") ?? AppColors.tealTint
        banner.layer.cornerRadius = 16
        banner.layer.masksToBounds = true
        
        let tagLabel = UILabel()
        tagLabel.translatesAutoresizingMaskIntoConstraints = false
        tagLabel.text = "UPCOMING NEXT"
        tagLabel.font = AppFonts.custom(.bold, size: 11)
        tagLabel.textColor = UIColor(named: "teal_accent") ?? AppColors.tealAccent
        
        let holidayTitle = UILabel()
        holidayTitle.translatesAutoresizingMaskIntoConstraints = false
        holidayTitle.text = "Christmas Day · 25 Dec"
        holidayTitle.font = AppFonts.custom(.bold, size: 18)
        holidayTitle.textColor = AppColors.royalBlue
        
        let dayDetail = UILabel()
        dayDetail.translatesAutoresizingMaskIntoConstraints = false
        dayDetail.text = "Friday · Mandatory Company Holiday"
        dayDetail.font = AppFonts.custom(.medium, size: 13)
        dayDetail.textColor = AppColors.textSecondary
        
        banner.addSubview(tagLabel)
        banner.addSubview(holidayTitle)
        banner.addSubview(dayDetail)
        
        NSLayoutConstraint.activate([
            tagLabel.topAnchor.constraint(equalTo: banner.topAnchor, constant: 16),
            tagLabel.leadingAnchor.constraint(equalTo: banner.leadingAnchor, constant: 16),
            
            holidayTitle.topAnchor.constraint(equalTo: tagLabel.bottomAnchor, constant: 6),
            holidayTitle.leadingAnchor.constraint(equalTo: banner.leadingAnchor, constant: 16),
            holidayTitle.trailingAnchor.constraint(equalTo: banner.trailingAnchor, constant: -16),
            
            dayDetail.topAnchor.constraint(equalTo: holidayTitle.bottomAnchor, constant: 4),
            dayDetail.leadingAnchor.constraint(equalTo: banner.leadingAnchor, constant: 16),
            dayDetail.trailingAnchor.constraint(equalTo: banner.trailingAnchor, constant: -16),
            dayDetail.bottomAnchor.constraint(equalTo: banner.bottomAnchor, constant: -16)
        ])
        
        mainStackView.addArrangedSubview(banner)
    }
    
    private func buildHolidaysList() {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 10
        
        let sectionTitle = UILabel()
        sectionTitle.text = "All Holidays"
        sectionTitle.font = AppFonts.custom(.bold, size: 18)
        sectionTitle.textColor = AppColors.textPrimary
        container.addArrangedSubview(sectionTitle)
        
        for h in holidays {
            let card = UIView()
            card.backgroundColor = AppColors.surface
            card.layer.cornerRadius = 14
            card.layer.borderWidth = 1
            card.layer.borderColor = UIColor(white: 0.92, alpha: 1.0).cgColor
            card.layer.masksToBounds = true
            
            // Date pill box on left
            let dateBox = UIView()
            dateBox.translatesAutoresizingMaskIntoConstraints = false
            dateBox.backgroundColor = h.isMandatory
                ? (UIColor(named: "approve_background") ?? AppColors.approveBackground)
                : AppColors.surfaceSecondary
            dateBox.layer.cornerRadius = 10
            dateBox.layer.masksToBounds = true
            
            let dateParts = h.dateString.components(separatedBy: " ")
            let dayNum = dateParts.first ?? ""
            let monthName = dateParts.count > 1 ? dateParts[1] : ""
            
            let numLabel = UILabel()
            numLabel.translatesAutoresizingMaskIntoConstraints = false
            numLabel.text = dayNum
            numLabel.font = AppFonts.custom(.bold, size: 16)
            numLabel.textColor = h.isMandatory ? AppColors.approvedGreen : AppColors.textPrimary
            numLabel.textAlignment = .center
            
            let monthLabel = UILabel()
            monthLabel.translatesAutoresizingMaskIntoConstraints = false
            monthLabel.text = monthName
            monthLabel.font = AppFonts.custom(.semiBold, size: 11)
            monthLabel.textColor = h.isMandatory ? AppColors.approvedGreen : AppColors.textSecondary
            monthLabel.textAlignment = .center
            
            dateBox.addSubview(numLabel)
            dateBox.addSubview(monthLabel)
            
            // Labels on right
            let nameLabel = UILabel()
            nameLabel.translatesAutoresizingMaskIntoConstraints = false
            nameLabel.text = h.name
            nameLabel.font = AppFonts.custom(.semiBold, size: 14)
            nameLabel.textColor = AppColors.textPrimary
            
            let subtitleLabel = UILabel()
            subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
            subtitleLabel.text = "\(h.dayOfWeek) · \(h.type)"
            subtitleLabel.font = AppFonts.custom(.regular, size: 12)
            subtitleLabel.textColor = AppColors.textSecondary
            
            card.addSubview(dateBox)
            card.addSubview(nameLabel)
            card.addSubview(subtitleLabel)
            
            NSLayoutConstraint.activate([
                dateBox.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
                dateBox.centerYAnchor.constraint(equalTo: card.centerYAnchor),
                dateBox.widthAnchor.constraint(equalToConstant: 44),
                dateBox.heightAnchor.constraint(equalToConstant: 44),
                
                numLabel.topAnchor.constraint(equalTo: dateBox.topAnchor, constant: 4),
                numLabel.centerXAnchor.constraint(equalTo: dateBox.centerXAnchor),
                
                monthLabel.topAnchor.constraint(equalTo: numLabel.bottomAnchor, constant: 1),
                monthLabel.centerXAnchor.constraint(equalTo: dateBox.centerXAnchor),
                
                nameLabel.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
                nameLabel.leadingAnchor.constraint(equalTo: dateBox.trailingAnchor, constant: 12),
                nameLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
                
                subtitleLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
                subtitleLabel.leadingAnchor.constraint(equalTo: dateBox.trailingAnchor, constant: 12),
                subtitleLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
                subtitleLabel.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
            ])
            
            container.addArrangedSubview(card)
        }
        
        mainStackView.addArrangedSubview(container)
    }
}
