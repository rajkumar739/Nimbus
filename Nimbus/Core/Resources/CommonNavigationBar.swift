//
//  CommonNavigationBar.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

/// Reusable top navigation header supporting configurable left/right action buttons
/// and left-aligned or centered titles using Nimbus `AppColors` and `AppFonts`.
@IBDesignable
public final class CommonNavigationBar: UIView {
    
    // MARK: - Types
    
    public enum TitleAlignment {
        case left
        case center
    }
    
    // MARK: - Constants
    
    public static let defaultHeight: CGFloat = 56
    private static let iconButtonSize: CGFloat = 40
    private static let horizontalPadding: CGFloat = 16
    private static let itemSpacing: CGFloat = 12
    
    // MARK: - UI Components
    
    public let leftButton: UIButton = {
        let button = UIButton(type: .system)
        button.backgroundColor = AppColors.cardSurface
        button.tintColor = AppColors.textPrimary
        button.setCornerRadius(12)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    public let titleLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.title2
        label.textColor = AppColors.textPrimary
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    public let rightButton: UIButton = {
        let button = UIButton(type: .system)
        button.backgroundColor = AppColors.cardSurface
        button.tintColor = AppColors.textPrimary
        button.setCornerRadius(12)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    public let separatorView: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.separator
        view.isHidden = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    // MARK: - Public Callbacks & Configuration
    
    public var onLeftTap: (() -> Void)?
    public var onRightTap: (() -> Void)?
    
    public var titleAlignment: TitleAlignment = .left {
        didSet { updateTitleConstraints() }
    }
    
    public var showsBottomSeparator: Bool = false {
        didSet { separatorView.isHidden = !showsBottomSeparator }
    }
    
    // MARK: - IBInspectable Support
    
    @IBInspectable public var titleText: String? {
        didSet { titleLabel.text = titleText }
    }
    
    @IBInspectable public var leftIconName: String? {
        didSet { setLeftSystemIcon(leftIconName) }
    }
    
    @IBInspectable public var rightIconName: String? {
        didSet { setRightSystemIcon(rightIconName) }
    }
    
    @IBInspectable public var centerTitle: Bool = false {
        didSet { titleAlignment = centerTitle ? .center : .left }
    }
    
    // MARK: - Dynamic Constraints
    
    private var titleLayoutConstraints: [NSLayoutConstraint] = []
    private var rightButtonWidthConstraint: NSLayoutConstraint?
    
    // MARK: - Initialization
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }
    
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }
    
    public convenience init(
        title: String? = nil,
        titleAlignment: TitleAlignment = .left,
        leftSystemIcon: String? = "chevron.left",
        rightSystemIcon: String? = nil,
        rightTitle: String? = nil,
        onLeftTap: (() -> Void)? = nil,
        onRightTap: (() -> Void)? = nil
    ) {
        self.init(frame: .zero)
        configure(
            title: title,
            titleAlignment: titleAlignment,
            leftSystemIcon: leftSystemIcon,
            rightSystemIcon: rightSystemIcon,
            rightTitle: rightTitle,
            onLeftTap: onLeftTap,
            onRightTap: onRightTap
        )
    }
    
    // MARK: - Setup
    
    private func commonInit() {
        backgroundColor = AppColors.background
        translatesAutoresizingMaskIntoConstraints = false
        
        addSubviews(leftButton, titleLabel, rightButton, separatorView)
        
        leftButton.addTarget(self, action: #selector(handleLeftTap), for: .touchUpInside)
        rightButton.addTarget(self, action: #selector(handleRightTap), for: .touchUpInside)
        
        let rightWidth = rightButton.widthAnchor.constraint(greaterThanOrEqualToConstant: Self.iconButtonSize)
        self.rightButtonWidthConstraint = rightWidth
        
        let separatorHeight = 1.0 / UIScreen.main.scale
        
        NSLayoutConstraint.activate([
            heightAnchor.constraint(greaterThanOrEqualToConstant: Self.defaultHeight),
            
            leftButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.horizontalPadding),
            leftButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            leftButton.widthAnchor.constraint(equalToConstant: Self.iconButtonSize),
            leftButton.heightAnchor.constraint(equalToConstant: Self.iconButtonSize),
            
            rightButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.horizontalPadding),
            rightButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            rightWidth,
            rightButton.heightAnchor.constraint(equalToConstant: Self.iconButtonSize),
            
            titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            
            separatorView.leadingAnchor.constraint(equalTo: leadingAnchor),
            separatorView.trailingAnchor.constraint(equalTo: trailingAnchor),
            separatorView.bottomAnchor.constraint(equalTo: bottomAnchor),
            separatorView.heightAnchor.constraint(equalToConstant: separatorHeight)
        ])
        
        setLeftSystemIcon("chevron.left")
        rightButton.isHidden = true
        updateTitleConstraints()
    }
    
    // MARK: - Public Configuration API
    
    /// Configures title, left/right icons or text, and tap actions in one call.
    public func configure(
        title: String? = nil,
        titleAlignment: TitleAlignment = .left,
        leftSystemIcon: String? = "chevron.left",
        rightSystemIcon: String? = nil,
        rightTitle: String? = nil,
        onLeftTap: (() -> Void)? = nil,
        onRightTap: (() -> Void)? = nil
    ) {
        titleLabel.text = title
        self.titleAlignment = titleAlignment
        self.onLeftTap = onLeftTap
        self.onRightTap = onRightTap
        
        setLeftSystemIcon(leftSystemIcon)
        
        if let rightTitle = rightTitle, !rightTitle.isEmpty {
            setRightTitle(rightTitle)
        } else {
            setRightSystemIcon(rightSystemIcon)
        }
    }
    
    /// Configures the left button with a custom `UIImage` (pass `nil` to hide).
    public func setLeftIcon(_ image: UIImage?, tintColor: UIColor = AppColors.textPrimary, backgroundColor: UIColor = AppColors.cardSurface) {
        if let image = image {
            leftButton.setImage(image, for: .normal)
            leftButton.setTitle(nil, for: .normal)
            leftButton.tintColor = tintColor
            leftButton.backgroundColor = backgroundColor
            leftButton.isHidden = false
        } else {
            leftButton.setImage(nil, for: .normal)
            leftButton.isHidden = true
        }
        updateTitleConstraints()
    }
    
    /// Configures the left button with an SF Symbol name (pass `nil` to hide).
    public func setLeftSystemIcon(_ systemName: String?, fallbackTitle: String = "<") {
        guard let systemName = systemName, !systemName.isEmpty else {
            setLeftIcon(nil)
            return
        }
        
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
            let image = UIImage(systemName: systemName, withConfiguration: config)
            setLeftIcon(image)
        } else {
            leftButton.setImage(nil, for: .normal)
            leftButton.setTitle(fallbackTitle, for: .normal)
            leftButton.titleLabel?.font = AppFonts.headline
            leftButton.setTitleColor(AppColors.textPrimary, for: .normal)
            leftButton.backgroundColor = AppColors.cardSurface
            leftButton.isHidden = false
            updateTitleConstraints()
        }
    }
    
    /// Configures the right button with a custom `UIImage` (pass `nil` to hide).
    public func setRightIcon(_ image: UIImage?, tintColor: UIColor = AppColors.textPrimary, backgroundColor: UIColor = AppColors.cardSurface) {
        if let image = image {
            rightButton.setImage(image, for: .normal)
            rightButton.setTitle(nil, for: .normal)
            rightButton.contentEdgeInsets = .zero
            rightButton.tintColor = tintColor
            rightButton.backgroundColor = backgroundColor
            rightButtonWidthConstraint?.constant = Self.iconButtonSize
            rightButton.isHidden = false
        } else {
            rightButton.setImage(nil, for: .normal)
            rightButton.setTitle(nil, for: .normal)
            rightButton.isHidden = true
        }
        updateTitleConstraints()
    }
    
    /// Configures the right button with an SF Symbol name (pass `nil` to hide).
    public func setRightSystemIcon(_ systemName: String?, fallbackTitle: String? = nil) {
        guard let systemName = systemName, !systemName.isEmpty else {
            setRightIcon(nil)
            return
        }
        
        if #available(iOS 13.0, *) {
            let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
            let image = UIImage(systemName: systemName, withConfiguration: config)
            setRightIcon(image)
        } else if let fallbackTitle = fallbackTitle {
            setRightTitle(fallbackTitle)
        } else {
            setRightIcon(nil)
        }
    }
    
    /// Configures the right button as a text/pill action (pass `nil` to hide).
    public func setRightTitle(
        _ title: String?,
        titleColor: UIColor = AppColors.royalBlue,
        backgroundColor: UIColor = AppColors.textBackground,
        font: UIFont = AppFonts.captionSemiBold
    ) {
        guard let title = title, !title.isEmpty else {
            rightButton.setTitle(nil, for: .normal)
            rightButton.isHidden = true
            updateTitleConstraints()
            return
        }
        
        rightButton.setImage(nil, for: .normal)
        rightButton.setTitle(title, for: .normal)
        rightButton.setTitleColor(titleColor, for: .normal)
        rightButton.titleLabel?.font = font
        rightButton.backgroundColor = backgroundColor
        rightButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        rightButtonWidthConstraint?.constant = Self.iconButtonSize
        rightButton.isHidden = false
        updateTitleConstraints()
    }
    
    // MARK: - ViewController Attachment Helper
    
    /// Attaches a `CommonNavigationBar` to the top safe area of a `UIViewController`.
    /// When `onLeftTap` is nil and a left icon is visible, tapping it pops or dismisses the controller.
    @discardableResult
    public static func attach(
        to viewController: UIViewController,
        title: String? = nil,
        titleAlignment: TitleAlignment = .left,
        leftSystemIcon: String? = "chevron.left",
        rightSystemIcon: String? = nil,
        rightTitle: String? = nil,
        onLeftTap: (() -> Void)? = nil,
        onRightTap: (() -> Void)? = nil
    ) -> CommonNavigationBar {
        let defaultBackAction: (() -> Void)? = onLeftTap ?? { [weak viewController] in
            guard let vc = viewController else { return }
            if let nav = vc.navigationController, nav.viewControllers.first != vc {
                nav.popViewController(animated: true)
            } else if vc.presentingViewController != nil {
                vc.dismiss(animated: true)
            }
        }
        
        let navBar = CommonNavigationBar(
            title: title,
            titleAlignment: titleAlignment,
            leftSystemIcon: leftSystemIcon,
            rightSystemIcon: rightSystemIcon,
            rightTitle: rightTitle,
            onLeftTap: defaultBackAction,
            onRightTap: onRightTap
        )
        
        viewController.view.addSubview(navBar)
        NSLayoutConstraint.activate([
            navBar.topAnchor.constraint(equalTo: viewController.view.safeAreaLayoutGuide.topAnchor),
            navBar.leadingAnchor.constraint(equalTo: viewController.view.leadingAnchor),
            navBar.trailingAnchor.constraint(equalTo: viewController.view.trailingAnchor),
            navBar.heightAnchor.constraint(equalToConstant: Self.defaultHeight)
        ])
        
        return navBar
    }
    
    // MARK: - Layout
    
    private func updateTitleConstraints() {
        NSLayoutConstraint.deactivate(titleLayoutConstraints)
        titleLayoutConstraints.removeAll()
        
        let leadingAnchorTarget = leftButton.isHidden ? leadingAnchor : leftButton.trailingAnchor
        let leadingOffset = leftButton.isHidden ? Self.horizontalPadding : Self.itemSpacing
        
        let trailingAnchorTarget = rightButton.isHidden ? trailingAnchor : rightButton.leadingAnchor
        let trailingOffset = rightButton.isHidden ? -Self.horizontalPadding : -Self.itemSpacing
        
        switch titleAlignment {
        case .left:
            titleLabel.textAlignment = .left
            titleLayoutConstraints = [
                titleLabel.leadingAnchor.constraint(equalTo: leadingAnchorTarget, constant: leadingOffset),
                titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchorTarget, constant: trailingOffset)
            ]
        case .center:
            titleLabel.textAlignment = .center
            titleLayoutConstraints = [
                titleLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
                titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchorTarget, constant: leadingOffset),
                titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchorTarget, constant: trailingOffset)
            ]
        }
        
        NSLayoutConstraint.activate(titleLayoutConstraints)
    }
    
    // MARK: - Actions
    
    @objc private func handleLeftTap() {
        onLeftTap?()
    }
    
    @objc private func handleRightTap() {
        onRightTap?()
    }
}
