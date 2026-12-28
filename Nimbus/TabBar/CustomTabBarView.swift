//
//  CustomTabBarView.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

// MARK: - Delegate Protocol

public protocol CustomTabBarViewDelegate: AnyObject {
    func customTabBarView(_ tabBarView: CustomTabBarView, didSelectTabAt index: Int)
}

// MARK: - Individual Tab Bar Item View

public final class CustomTabBarItemView: UIView {
    
    // MARK: - Properties
    
    public let tabItem: CustomTabBarItem
    public private(set) var isTabSelected: Bool = false
    
    // UI Elements
    private let pillContainerView = UIView()
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    
    // MARK: - Initialization
    
    public init(tabItem: CustomTabBarItem) {
        self.tabItem = tabItem
        super.init(frame: .zero)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - UI Setup
    
    private func setupViews() {
        translatesAutoresizingMaskIntoConstraints = false
        isUserInteractionEnabled = true
        
        // Pill container behind the icon
        pillContainerView.translatesAutoresizingMaskIntoConstraints = false
        pillContainerView.layer.cornerRadius = 10
        pillContainerView.layer.masksToBounds = true
        pillContainerView.isUserInteractionEnabled = false
        addSubview(pillContainerView)
        
        // Icon Image View inside pill
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.contentMode = .scaleAspectFit
        iconImageView.image = tabItem.image
        pillContainerView.addSubview(iconImageView)
        
        // Title Label under pill
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = tabItem.title
        titleLabel.textAlignment = .center
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.8
        addSubview(titleLabel)
        
        // Auto Layout Constraints exactly matching reference design (82pt height, 36x36 pill, 20x20 icon)
        NSLayoutConstraint.activate([
            // Pill container centered horizontally, 14pt from top
            pillContainerView.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            pillContainerView.centerXAnchor.constraint(equalTo: centerXAnchor),
            pillContainerView.widthAnchor.constraint(equalToConstant: 36),
            pillContainerView.heightAnchor.constraint(equalToConstant: 36),
            
            // Icon centered inside pill
            iconImageView.centerXAnchor.constraint(equalTo: pillContainerView.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: pillContainerView.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 20),
            iconImageView.heightAnchor.constraint(equalToConstant: 20),
            
            // Title label positioned below pill
            titleLabel.topAnchor.constraint(equalTo: pillContainerView.bottomAnchor, constant: 5),
            titleLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 2),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2)
        ])
        
        // Apply initial unselected state
        applyState(isSelected: false, animated: false)
    }
    
    // MARK: - State Management
    
    public func setSelected(_ isSelected: Bool, animated: Bool = true) {
        guard isTabSelected != isSelected else { return }
        isTabSelected = isSelected
        applyState(isSelected: isSelected, animated: animated)
    }
    
    private func applyState(isSelected: Bool, animated: Bool) {
        let pillColor: UIColor = isSelected
            ? (UIColor(named: "teal_tint") ?? AppColors.tealTint)
            : .clear
        let tintColor: UIColor = isSelected
            ? (UIColor(named: "royal_blue") ?? AppColors.royalBlue)
            : (UIColor(named: "text_muted") ?? AppColors.textSecondary)
        let font: UIFont = isSelected
            ? AppFonts.custom(.bold, size: 11)
            : AppFonts.custom(.medium, size: 11)
        
        let updates = {
            self.pillContainerView.backgroundColor = pillColor
            self.iconImageView.tintColor = tintColor
            self.titleLabel.textColor = tintColor
            self.titleLabel.font = font
            
            if isSelected {
                self.pillContainerView.transform = CGAffineTransform(scaleX: 1.05, y: 1.05)
            } else {
                self.pillContainerView.transform = .identity
            }
        }
        
        if animated {
            UIView.animate(
                withDuration: 0.28,
                delay: 0,
                usingSpringWithDamping: 0.72,
                initialSpringVelocity: 0.6,
                options: [.curveEaseInOut, .allowUserInteraction],
                animations: updates
            ) { _ in
                if isSelected {
                    UIView.animate(withDuration: 0.15) {
                        self.pillContainerView.transform = .identity
                    }
                }
            }
        } else {
            updates()
            self.pillContainerView.transform = .identity
        }
    }
}

// MARK: - Custom Tab Bar View Container

public final class CustomTabBarView: UIView {
    
    // MARK: - Constants
    
    public static let totalHeight: CGFloat = 82.0
    public static let defaultContentHeight: CGFloat = 48.0
    
    // MARK: - Properties
    
    public weak var delegate: CustomTabBarViewDelegate?
    public var onTabSelected: ((Int) -> Void)?
    
    public private(set) var selectedIndex: Int = 0
    private var itemViews: [CustomTabBarItemView] = []
    
    // UI Elements
    private let topSeparator = UIView()
    private let backgroundCardView = UIView()
    private let stackView = UIStackView()
    private let feedbackGenerator = UISelectionFeedbackGenerator()
    
    // MARK: - Initialization
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - UI Setup
    
    private func setupUI() {
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear
        
        // Background card container
        backgroundCardView.translatesAutoresizingMaskIntoConstraints = false
        backgroundCardView.backgroundColor = AppColors.surface
        addSubview(backgroundCardView)
        
        // Top separator hairline
        topSeparator.translatesAutoresizingMaskIntoConstraints = false
        topSeparator.backgroundColor = UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(white: 0.25, alpha: 0.6)
                : UIColor(red: 0.90, green: 0.92, blue: 0.95, alpha: 1.0)
        }
        addSubview(topSeparator)
        
        // Horizontal stack for tab items
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.alignment = .fill
        stackView.spacing = 0
        addSubview(stackView)
        
        NSLayoutConstraint.activate([
            // Exact 82pt total height matching design
            heightAnchor.constraint(equalToConstant: CustomTabBarView.totalHeight),
            
            // Background extends to all edges
            backgroundCardView.topAnchor.constraint(equalTo: topAnchor),
            backgroundCardView.leadingAnchor.constraint(equalTo: leadingAnchor),
            backgroundCardView.trailingAnchor.constraint(equalTo: trailingAnchor),
            backgroundCardView.bottomAnchor.constraint(equalTo: bottomAnchor),
            
            // Top separator hairline
            topSeparator.topAnchor.constraint(equalTo: topAnchor),
            topSeparator.leadingAnchor.constraint(equalTo: leadingAnchor),
            topSeparator.trailingAnchor.constraint(equalTo: trailingAnchor),
            topSeparator.heightAnchor.constraint(equalToConstant: 0.75),
            
            // Stack view fills the bar
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        
        buildTabItems()
        feedbackGenerator.prepare()
    }
    
    private func buildTabItems() {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        itemViews.removeAll()
        
        for (index, tab) in CustomTabBarItem.allCases.enumerated() {
            let itemView = CustomTabBarItemView(tabItem: tab)
            itemView.tag = index
            
            let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleItemTap(_:)))
            itemView.addGestureRecognizer(tapGesture)
            
            stackView.addArrangedSubview(itemView)
            itemViews.append(itemView)
        }
        
        // Default select first item
        selectTab(at: 0, animated: false)
    }
    
    // MARK: - Actions
    
    @objc private func handleItemTap(_ gesture: UITapGestureRecognizer) {
        guard let itemView = gesture.view as? CustomTabBarItemView else { return }
        let tappedIndex = itemView.tag
        
        feedbackGenerator.selectionChanged()
        selectTab(at: tappedIndex, animated: true)
        
        delegate?.customTabBarView(self, didSelectTabAt: tappedIndex)
        onTabSelected?(tappedIndex)
    }
    
    // MARK: - Public API
    
    public func selectTab(at index: Int, animated: Bool = true) {
        guard index >= 0 && index < itemViews.count else { return }
        selectedIndex = index
        
        for (i, itemView) in itemViews.enumerated() {
            itemView.setSelected(i == index, animated: animated)
        }
    }
    
    public func updateBadge(at index: Int, count: Int?) {
        // Can be extended for notification / request badges if required
    }
}
