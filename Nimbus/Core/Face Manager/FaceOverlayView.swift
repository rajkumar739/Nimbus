//
//  FaceOverlayView.swift
//  Nimbus
//
//  Reusable UIKit overlay view displaying a semi-transparent cutout oval,
//  dynamic status-colored border, animated frame progress ring, and real-time guidance pill.
//

import UIKit

public final class FaceOverlayView: UIView {
    
    // MARK: - UI Components
    
    private let maskLayer = CAShapeLayer()
    private let ovalBorderLayer = CAShapeLayer()
    private let progressLayer = CAShapeLayer()
    
    private let guidanceContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = AppColors.guidanceOverlay
        view.layer.cornerRadius = 20
        view.clipsToBounds = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private let statusIconImageView: UIImageView = {
        let iv = UIImageView()
        iv.tintColor = AppColors.textOnPrimary
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()
    
    private let guidanceLabel: UILabel = {
        let label = UILabel()
        label.textColor = AppColors.textOnPrimary
        label.font = AppFonts.custom(.semiBold, size: 15)
        label.textAlignment = .center
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let progressLabel: UILabel = {
        let label = UILabel()
        label.textColor = UIColor(white: 0.9, alpha: 1.0)
        label.font = UIFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    // MARK: - Properties
    
    public private(set) var ovalRect: CGRect = .zero
    
    private var guidanceTopConstraint: NSLayoutConstraint?
    private let hapticFeedback = UINotificationFeedbackGenerator()
    private let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
    
    // MARK: - Initializer
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }
    
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }
    
    // MARK: - Setup
    
    private func setupViews() {
        backgroundColor = .clear
        isUserInteractionEnabled = false
        
        // Guidance Pill Layout
        addSubview(guidanceContainerView)
        guidanceContainerView.addSubview(statusIconImageView)
        guidanceContainerView.addSubview(guidanceLabel)
        addSubview(progressLabel)
        
        let topConstraint = guidanceContainerView.topAnchor.constraint(equalTo: topAnchor, constant: 0)
        guidanceTopConstraint = topConstraint

        NSLayoutConstraint.activate([
            topConstraint,
            guidanceContainerView.centerXAnchor.constraint(equalTo: centerXAnchor),
            guidanceContainerView.heightAnchor.constraint(equalToConstant: 44),
            
            statusIconImageView.leadingAnchor.constraint(equalTo: guidanceContainerView.leadingAnchor, constant: 16),
            statusIconImageView.centerYAnchor.constraint(equalTo: guidanceContainerView.centerYAnchor),
            statusIconImageView.widthAnchor.constraint(equalToConstant: 20),
            statusIconImageView.heightAnchor.constraint(equalToConstant: 20),
            
            guidanceLabel.leadingAnchor.constraint(equalTo: statusIconImageView.trailingAnchor, constant: 8),
            guidanceLabel.trailingAnchor.constraint(equalTo: guidanceContainerView.trailingAnchor, constant: -18),
            guidanceLabel.centerYAnchor.constraint(equalTo: guidanceContainerView.centerYAnchor),
            
            progressLabel.topAnchor.constraint(equalTo: guidanceContainerView.bottomAnchor, constant: 8),
            progressLabel.centerXAnchor.constraint(equalTo: centerXAnchor)
        ])
        
        // Configure Layers
        maskLayer.fillRule = .evenOdd
        maskLayer.fillColor = AppColors.cameraBackdropOverlay.cgColor
        layer.addSublayer(maskLayer)
        
        ovalBorderLayer.fillColor = UIColor.clear.cgColor
        ovalBorderLayer.lineWidth = 3.5
        ovalBorderLayer.strokeColor = AppColors.translucentWhiteBorder.cgColor
        layer.addSublayer(ovalBorderLayer)
        
        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.lineWidth = 5.0
        progressLayer.strokeColor = AppColors.feedbackSuccess.cgColor
        progressLayer.lineCap = .round
        progressLayer.strokeEnd = 0.0
        layer.addSublayer(progressLayer)
        
        updateGuidance(text: AppConstants.Face.Common.positionFaceInOval, color: AppColors.textOnPrimary, iconName: "faceid")
    }
    
    // MARK: - Layout Subviews
    
    public override func layoutSubviews() {
        super.layoutSubviews()
        
        guard bounds.width > 0, bounds.height > 0 else { return }
        
        // Define centered oval (width = 72% of screen width, height = 1.35x width)
        let ovalWidth = bounds.width * 0.72
        let ovalHeight = ovalWidth * 1.35
        let ovalX = (bounds.width - ovalWidth) / 2
        let ovalY = (bounds.height - ovalHeight) / 2 - 25
        self.ovalRect = CGRect(x: ovalX, y: ovalY, width: ovalWidth, height: ovalHeight)
        
        // Mask Layer: Full rect minus oval path
        let path = UIBezierPath(rect: bounds)
        let ovalPath = UIBezierPath(ovalIn: ovalRect)
        path.append(ovalPath)
        maskLayer.path = path.cgPath
        
        // Oval Border Layer
        ovalBorderLayer.path = ovalPath.cgPath
        
        // Progress Layer
        progressLayer.path = ovalPath.cgPath
        
        // Position guidance pill 24pt below the oval
        guidanceTopConstraint?.constant = ovalRect.maxY + 24
    }
    
    // MARK: - Public State Updates
    
    /// Updates visual feedback based on face quality assessment.
    public func updateQuality(_ assessment: FaceQualityAssessment) {
        let status = assessment.status
        let message = status.userGuidanceMessage
        let color = status.feedbackColor
        
        let iconName: String
        switch status {
        case .valid:
            iconName = "checkmark.circle.fill"
        case .multipleFaces:
            iconName = "person.2.slash.fill"
        case .eyesClosed:
            iconName = "eye.slash.fill"
        case .lookStraight:
            iconName = "arrow.triangle.2.circlepath.camera.fill"
        default:
            iconName = "faceid"
        }
        
        updateGuidance(text: message, color: color, iconName: iconName)
        
        UIView.animate(withDuration: 0.25) {
            self.ovalBorderLayer.strokeColor = color.cgColor
        }
    }
    
    /// Updates multi-frame progress ring (e.g. 1 of 4, 2 of 4...).
    public func updateProgress(current: Int, total: Int) {
        guard total > 0 else { return }
        let progress = CGFloat(current) / CGFloat(total)
        
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.2)
        progressLayer.strokeEnd = progress
        CATransaction.commit()
        
        impactFeedback.impactOccurred()
        
        if current > 0 {
            progressLabel.text = AppConstants.Face.Verification.capturingFrame(current: current, total: total)
            progressLabel.isHidden = false
        } else {
            progressLabel.isHidden = true
        }
    }
    
    /// Displays success state with completion animation.
    public func showSuccess(message: String = AppConstants.Face.Verification.verificationSuccessful) {
        hapticFeedback.notificationOccurred(.success)
        updateGuidance(text: message, color: AppColors.successGreen, iconName: "checkmark.circle.fill")
        progressLayer.strokeEnd = 1.0
        ovalBorderLayer.strokeColor = AppColors.successGreen.cgColor
    }
    
    /// Displays failure state with error vibration.
    public func showError(message: String) {
        hapticFeedback.notificationOccurred(.error)
        updateGuidance(text: message, color: AppColors.dangerRed, iconName: "xmark.circle.fill")
        progressLayer.strokeEnd = 0.0
        ovalBorderLayer.strokeColor = AppColors.dangerRed.cgColor
    }
    
    private func updateGuidance(text: String, color: UIColor, iconName: String) {
        guidanceLabel.text = text
        guidanceContainerView.layer.borderColor = color.withAlphaComponent(0.4).cgColor
        guidanceContainerView.layer.borderWidth = 1.0
        
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        if let icon = UIImage(systemName: iconName, withConfiguration: config) {
            statusIconImageView.image = icon
            statusIconImageView.tintColor = color
        }
    }
}
