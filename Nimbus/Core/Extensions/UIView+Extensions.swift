//
//  UIView+Extensions.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

public extension UIView {
    
    /// Adds multiple subviews in a single statement
    func addSubviews(_ views: UIView...) {
        views.forEach { addSubview($0) }
    }
    
    /// Pins view to superview margins or edges using Auto Layout
    func pinToEdges(of superview: UIView, insets: UIEdgeInsets = .zero) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: superview.topAnchor, constant: insets.top),
            leadingAnchor.constraint(equalTo: superview.leadingAnchor, constant: insets.left),
            trailingAnchor.constraint(equalTo: superview.trailingAnchor, constant: -insets.right),
            bottomAnchor.constraint(equalTo: superview.bottomAnchor, constant: -insets.bottom)
        ])
    }
    
    /// Sets corner radius and clips to bounds
    func setCornerRadius(_ radius: CGFloat) {
        layer.cornerRadius = radius
        layer.masksToBounds = true
    }
    
    /// Sets border with specified width and color
    func setBorder(width: CGFloat, color: UIColor) {
        layer.borderWidth = width
        layer.borderColor = color.cgColor
    }
    
    /// Adds smooth elevation shadow
    func addShadow(
        color: UIColor = UIColor.black,
        opacity: Float = 0.08,
        offset: CGSize = CGSize(width: 0, height: 4),
        radius: CGFloat = 8
    ) {
        layer.shadowColor = color.cgColor
        layer.shadowOpacity = opacity
        layer.shadowOffset = offset
        layer.shadowRadius = radius
        layer.masksToBounds = false
    }
    
    /// Performs a tactile horizontal shake animation (ideal for invalid OTP or phone number feedback)
    func shake(duration: TimeInterval = 0.4) {
        let animation = CAKeyframeAnimation(keyPath: "transform.translation.x")
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        animation.duration = duration
        animation.values = [-12.0, 12.0, -8.0, 8.0, -4.0, 4.0, 0.0]
        layer.add(animation, forKey: "shake")
        
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
    
        /// Adds the NIMBUS vertical gradient behind all subviews.
    func addNimbusGradient() {
        // Remove any old gradient to avoid stacking layers
        layer.sublayers?.removeAll(where: { $0.name == "nimbusGradient" })
        
        let gradient = CAGradientLayer()
        gradient.name = "nimbusGradient"
        gradient.frame = bounds
        gradient.colors = [
            UIColor(hex: "37319F").cgColor,
            UIColor(hex: "4D48DB").cgColor,
            UIColor(hex: "4C63C5").cgColor
        ]
        gradient.locations = [0.0, 0.65, 1.0]
        gradient.startPoint = CGPoint(x: 0.5, y: 0.0)  // top
        gradient.endPoint   = CGPoint(x: 0.5, y: 1.0)  // bottom
        layer.insertSublayer(gradient, at: 0)
    }
}

public extension UISegmentedControl {
    
    /// Applies standard Nimbus segmented control styling using AppColors and AppFonts
    func applyNimbusSegmentStyle() {
        selectedSegmentTintColor = AppColors.background
        backgroundColor = AppColors.surfaceSecondary
        setCornerRadius(16)
        
        let normalAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: AppColors.textSecondary,
            .font: AppFonts.subheadlineMedium
        ]
        let selectedAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: AppColors.royalBlue,
            .font: AppFonts.subheadlineBold
        ]
        
        setTitleTextAttributes(normalAttributes, for: .normal)
        setTitleTextAttributes(selectedAttributes, for: .selected)
    }
}
