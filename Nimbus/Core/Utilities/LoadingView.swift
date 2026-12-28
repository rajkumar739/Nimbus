//
//  LoadingView.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// Reusable full-screen or container loading HUD with backdrop blur and spinner.
public final class LoadingView: UIView {
    
    private let activityIndicator: UIActivityIndicatorView = {
        let indicator: UIActivityIndicatorView
        if #available(iOS 13.0, *) {
            indicator = UIActivityIndicatorView(style: .large)
            indicator.color = AppColors.royalBlue
        } else {
            indicator = UIActivityIndicatorView(style: .whiteLarge)
            indicator.color = AppColors.royalBlue
        }
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.surface
        view.setCornerRadius(16)
        view.setBorder(width: 1, color: AppColors.border)
        view.addShadow(opacity: 0.12, radius: 12)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private let messageLabel: UILabel = {
        let label = UILabel()
        label.font = AppFonts.subheadlineMedium
        label.textColor = AppColors.textPrimary
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    // MARK: - Initializer
    
    public init(message: String? = "Verifying...") {
        super.init(frame: .zero)
        messageLabel.text = message
        setupView()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupView() {
        backgroundColor = UIColor.black.withAlphaComponent(0.3)
        translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(containerView)
        containerView.addSubviews(activityIndicator, messageLabel)
        
        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: centerYAnchor),
            containerView.widthAnchor.constraint(greaterThanOrEqualToConstant: 140),
            containerView.heightAnchor.constraint(greaterThanOrEqualToConstant: 110),
            
            activityIndicator.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 20),
            activityIndicator.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            
            messageLabel.topAnchor.constraint(equalTo: activityIndicator.bottomAnchor, constant: 14),
            messageLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            messageLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
            messageLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -16)
        ])
    }
    
    public func start() {
        activityIndicator.startAnimating()
        alpha = 0
        UIView.animate(withDuration: 0.25) {
            self.alpha = 1.0
        }
    }
    
    public func stop() {
        activityIndicator.stopAnimating()
        UIView.animate(withDuration: 0.25, animations: {
            self.alpha = 0
        }) { _ in
            self.removeFromSuperview()
        }
    }
}
