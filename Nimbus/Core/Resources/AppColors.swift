//
//  AppColors.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// Centralized color management for the Nimbus application.
/// Provides semantic color tokens, dynamic light/dark mode support, and brand color palettes.
public enum AppColors {
    
    // MARK: - Brand Colors
    
    /// Royal Blue - Primary brand accent color
    public static let royalBlue = UIColor(named: "royal_blue") ?? UIColor(hex: "#4F46E5")
    
    /// Teal Accent - Secondary brand accent color
    public static let tealAccent = UIColor(named: "teal_accent") ?? UIColor(hex: "#0D9488")
    
    /// Teal Tint - Soft teal background highlight
    public static let tealTint = UIColor(named: "teal_tint") ?? UIColor(hex: "#D9F7F5")
    
    /// Approved Green - Success state and badge color
    public static let approvedGreen = UIColor(named: "approved") ?? UIColor(hex: "#15803D")
    
    /// Approved Background - Light green container background
    public static let approveBackground = UIColor(named: "approve_background") ?? UIColor(hex: "#DCFCE7")
    
    /// Card Surface - Soft slate card background
    public static let cardSurface = UIColor(named: "card_surface") ?? UIColor(hex: "#F1F3F9")
    
    /// Text Background - Soft indigo/blue pill background
    public static let textBackground = UIColor(named: "text_background") ?? UIColor(hex: "#EEF2FF")
    
    /// Amber Text - Badge/status text for state or pending labels
    public static let amberText = UIColor(named: "amber_text") ?? UIColor(hex: "#B45309")
    
    /// Amber Background - Soft amber pill background
    public static let amberBackground = UIColor(named: "amber_background") ?? UIColor(hex: "#FEF0D2")
    
    /// High Priority Text - Red text for high priority badges
    public static let highText = UIColor(named: "high_text") ?? UIColor(hex: "#B91C1C")
    
    /// High Priority Background - Soft red pill background
    public static let highBackground = UIColor(named: "tint_text") ?? UIColor(hex: "#FDE2E2")
    
    // MARK: - Semantic Background Colors
    
    /// Main view background supporting light and dark modes
    public static let background: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#0F172A")
                    : UIColor(hex: "#FFFFFF")
            }
        }
        return UIColor.white
    }()
    
    /// Card and secondary surface background
    public static let surface: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#1E293B")
                    : UIColor(hex: "#F8FAFC")
            }
        }
        return UIColor(hex: "#F8FAFC")
    }()
    
    /// Tertiary background for input containers and chips
    public static let surfaceSecondary: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#334155")
                    : UIColor(hex: "#F1F5F9")
            }
        }
        return UIColor(hex: "#F1F5F9")
    }()
    
    // MARK: - Semantic Text Colors
    
    /// Primary high-contrast text color for headings and inputs
    public static let textPrimary: UIColor = {
        if let named = UIColor(named: "primary_text") { return named }
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#F8FAFC")
                    : UIColor(hex: "#0F172A")
            }
        }
        return UIColor(hex: "#0F172A")
    }()
    
    /// Secondary subtitle, description, and helper text
    public static let textSecondary: UIColor = {
        if let named = UIColor(named: "text_muted") { return named }
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#94A3B8")
                    : UIColor(hex: "#64748B")
            }
        }
        return UIColor(hex: "#64748B")
    }()
    
    /// Subtle placeholder text color
    public static let textPlaceholder: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#64748B")
                    : UIColor(hex: "#94A3B8")
            }
        }
        return UIColor(hex: "#94A3B8")
    }()
    
    /// Inverted white text for dark buttons and banners
    public static let textOnPrimary: UIColor = .white
    
    // MARK: - Semantic Borders & Separators
    
    /// Default subtle border color for inputs and cards
    public static let border: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#334155")
                    : UIColor(hex: "#E2E8F0")
            }
        }
        return UIColor(hex: "#E2E8F0")
    }()
    
    /// Active / focused state border
    public static let borderFocused: UIColor = royalBlue
    
    /// Error state border
    public static let borderError: UIColor = UIColor(hex: "#EF4444")
    
    /// Subtle divider separator
    public static let separator: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#1E293B")
                    : UIColor(hex: "#E2E8F0")
            }
        }
        return UIColor(hex: "#E2E8F0")
    }()
    
    // MARK: - State & Status Colors
    
    /// Destructive or validation failure state
    public static let error: UIColor = UIColor(hex: "#EF4444")
    
    /// Light background tint for error banners
    public static let errorBackground: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#450A0A")
                    : UIColor(hex: "#FEF2F2")
            }
        }
        return UIColor(hex: "#FEF2F2")
    }()
    
    /// Success confirmation state
    public static let success: UIColor = UIColor(hex: "#10B981")
    
    /// Warning or countdown alert state
    public static let warning: UIColor = UIColor(hex: "#F59E0B")
    
    // MARK: - Interactive Button Colors
    
    /// Enabled primary CTA button background
    public static let buttonPrimary: UIColor = royalBlue
    
    /// Pressed/highlighted primary CTA button background
    public static let buttonHighlighted: UIColor = UIColor(hex: "#4338CA")
    
    /// Disabled CTA button background
    public static let buttonDisabled: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#1E293B")
                    : UIColor(hex: "#E2E8F0")
            }
        }
        return UIColor(hex: "#E2E8F0")
    }()
    
    /// Disabled CTA button title color
    public static let buttonDisabledTitle: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#475569")
                    : UIColor(hex: "#94A3B8")
            }
        }
        return UIColor(hex: "#94A3B8")
    }()
    
    // MARK: - OTP Input Specific Colors
    
    /// Background color for each OTP digit container
    public static let otpBoxBackground: UIColor = {
        if #available(iOS 13.0, *) {
            return UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                    ? UIColor(hex: "#1E293B")
                    : UIColor(hex: "#F8FAFC")
            }
        }
        return UIColor(hex: "#F8FAFC")
    }()
    
    /// Normal border for OTP digit box
    public static let otpBoxBorder: UIColor = border
    
    /// Active/focused border for OTP digit box
    public static let otpBoxBorderActive: UIColor = royalBlue
    
    /// Filled state border for OTP digit box
    public static let otpBoxBorderFilled: UIColor = royalBlue.withAlphaComponent(0.6)
    
    // MARK: - Biometric & Face Camera Colors
    
    /// Emerald green (#2ECC71) used for valid face quality indicator
    public static let feedbackSuccess: UIColor = UIColor(hex: "#2ECC71")
    
    /// Amber warning (#F39C12) used for face quality alignment/distance alerts
    public static let feedbackWarning: UIColor = UIColor(hex: "#F39C12")
    
    /// Crimson error (#E74C3C) used for face quality rejections
    public static let feedbackError: UIColor = UIColor(hex: "#E74C3C")
    
    /// Blue info (#3B82F6) used for detecting/stabilizing state
    public static let feedbackInfo: UIColor = UIColor(hex: "#3B82F6")
    
    /// Vibrant confirmation and registration green (#22C55E)
    public static let successGreen: UIColor = UIColor(hex: "#22C55E")
    
    /// Critical alert and failure red (#EF4444)
    public static let dangerRed: UIColor = UIColor(hex: "#EF4444")
    
    /// Dark backdrop overlay (alpha 0.65) for face camera mask
    public static let cameraBackdropOverlay: UIColor = UIColor.black.withAlphaComponent(0.65)
    
    /// Guidance pill dark background (alpha 0.75)
    public static let guidanceOverlay: UIColor = UIColor.black.withAlphaComponent(0.75)
    
    /// Translucent white border (alpha 0.70) for camera oval guide
    public static let translucentWhiteBorder: UIColor = UIColor.white.withAlphaComponent(0.70)
}

// MARK: - UIColor Hex Extension
public extension UIColor {
    
    /// Initialize a UIColor with a hex string (e.g. "#4F46E5" or "4F46E5", with optional alpha).
    convenience init(hex: String, alpha: CGFloat = 1.0) {
        var cleanHex = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        
        if cleanHex.hasPrefix("#") {
            cleanHex.remove(at: cleanHex.startIndex)
        }
        
        var rgbValue: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&rgbValue)
        
        if cleanHex.count == 6 {
            self.init(
                red: CGFloat((rgbValue & 0xFF0000) >> 16) / 255.0,
                green: CGFloat((rgbValue & 0x00FF00) >> 8) / 255.0,
                blue: CGFloat(rgbValue & 0x0000FF) / 255.0,
                alpha: alpha
            )
        } else if cleanHex.count == 8 {
            self.init(
                red: CGFloat((rgbValue & 0xFF000000) >> 24) / 255.0,
                green: CGFloat((rgbValue & 0x00FF0000) >> 16) / 255.0,
                blue: CGFloat((rgbValue & 0x0000FF00) >> 8) / 255.0,
                alpha: CGFloat(rgbValue & 0x000000FF) / 255.0
            )
        } else {
            self.init(white: 0.5, alpha: alpha)
        }
    }
}
