//
//  AppFonts.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// Centralized custom font management for the Nimbus application.
/// Provides access to the bundled `Inter` font family with graceful system font fallbacks.
public enum AppFonts {
    
    // MARK: - Font Weight Enum
    
    public enum Weight {
        case thin
        case extraLight
        case light
        case regular
        case medium
        case semiBold
        case bold
        case extraBold
        case black
        
        /// Corresponding Inter PostScript font name
        var interName: String {
            switch self {
            case .thin: return "Inter-Thin"
            case .extraLight: return "Inter-ExtraLight"
            case .light: return "Inter-Light"
            case .regular: return "Inter-Regular"
            case .medium: return "Inter-Medium"
            case .semiBold: return "Inter-SemiBold"
            case .bold: return "Inter-Bold"
            case .extraBold: return "Inter-ExtraBold"
            case .black: return "Inter-Black"
            }
        }
        
        /// UIKit fallback system weight
        var systemWeight: UIFont.Weight {
            switch self {
            case .thin: return .thin
            case .extraLight: return .ultraLight
            case .light: return .light
            case .regular: return .regular
            case .medium: return .medium
            case .semiBold: return .semibold
            case .bold: return .bold
            case .extraBold: return .heavy
            case .black: return .black
            }
        }
    }
    
    // MARK: - Factory Methods
    
    /// Returns a custom Inter font or falls back to system font if unavailable.
    public static func custom(_ weight: Weight, size: CGFloat) -> UIFont {
        if let customFont = UIFont(name: weight.interName, size: size) {
            return customFont
        }
        return UIFont.systemFont(ofSize: size, weight: weight.systemWeight)
    }
    
    // MARK: - Semantic Typography Tokens
    
    /// Display / Hero Large Title (32pt Bold)
    public static var largeTitle: UIFont {
        return custom(.bold, size: 32)
    }
    
    /// Screen Title 1 (28pt Bold)
    public static var title1: UIFont {
        return custom(.bold, size: 28)
    }
    
    /// Section Title 2 (22pt Bold)
    public static var title2: UIFont {
        return custom(.bold, size: 22)
    }
    
    /// Card / Subtitle Title 3 (20pt SemiBold)
    public static var title3: UIFont {
        return custom(.semiBold, size: 20)
    }
    
    /// Section Header (18pt Bold)
    public static var sectionHeader: UIFont {
        return custom(.bold, size: 18)
    }
    
    /// Section Headline (17pt SemiBold)
    public static var headline: UIFont {
        return custom(.semiBold, size: 17)
    }
    
    /// Card Title (16pt SemiBold)
    public static var cardTitle: UIFont {
        return custom(.semiBold, size: 16)
    }
    
    /// Standard Body Text (16pt Regular)
    public static var body: UIFont {
        return custom(.regular, size: 16)
    }
    
    /// Emphasized Body Text (16pt Medium)
    public static var bodyMedium: UIFont {
        return custom(.medium, size: 16)
    }
    
    /// Callout text (15pt Regular)
    public static var callout: UIFont {
        return custom(.regular, size: 15)
    }
    
    /// Subheadline Text (14pt Regular)
    public static var subheadline: UIFont {
        return custom(.regular, size: 14)
    }
    
    /// Emphasized Subheadline (14pt Medium)
    public static var subheadlineMedium: UIFont {
        return custom(.medium, size: 14)
    }
    
    /// Bold Subheadline (14pt Bold)
    public static var subheadlineBold: UIFont {
        return custom(.bold, size: 14)
    }
    
    /// Footnote / Helper Text (13pt Regular)
    public static var footnote: UIFont {
        return custom(.regular, size: 13)
    }
    
    /// Caption Small Text (12pt Regular)
    public static var caption: UIFont {
        return custom(.regular, size: 12)
    }
    
    /// Emphasized Caption Text (12pt Medium)
    public static var captionMedium: UIFont {
        return custom(.medium, size: 12)
    }
    
    /// SemiBold Caption / Badge Text (12pt SemiBold)
    public static var captionSemiBold: UIFont {
        return custom(.semiBold, size: 12)
    }
    
    /// Primary Button Title (16pt SemiBold)
    public static var button: UIFont {
        return custom(.semiBold, size: 16)
    }
    
    /// Secondary / Small Button Title (14pt SemiBold)
    public static var buttonSmall: UIFont {
        return custom(.semiBold, size: 14)
    }
    
    /// OTP Digits in input boxes (28pt Bold)
    public static var otpDigit: UIFont {
        return custom(.bold, size: 28)
    }
    
    /// Phone number input field (18pt Medium)
    public static var phoneInput: UIFont {
        return custom(.medium, size: 18)
    }
    
    /// Country code picker text (16pt SemiBold)
    public static var countryCode: UIFont {
        return custom(.semiBold, size: 16)
    }
}
