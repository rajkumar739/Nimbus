//
//  CustomTabBarItem.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// Defines all tabs available in the Nimbus bottom navigation bar.
public enum CustomTabBarItem: Int, CaseIterable {
    case home = 0
    case attendance
    case leave
    case holidays
    case more
    
    /// Display title for the tab item
    public var title: String {
        switch self {
        case .home: return "Home"
        case .attendance: return "Attendance"
        case .leave: return "Leave"
        case .holidays: return "Holidays"
        case .more: return "More"
        }
    }
    
    /// Asset name in xcassets catalog
    public var assetImageName: String {
        switch self {
        case .home: return "home_icon"
        case .attendance: return "attendance_icon"
        case .leave: return "leave_icon"
        case .holidays: return "holidays_icon"
        case .more: return "more_icon"
        }
    }
    
    /// Fallback SF Symbol name if asset is unavailable
    public var fallbackSystemImage: String {
        switch self {
        case .home: return "house.fill"
        case .attendance: return "clock"
        case .leave: return "calendar"
        case .holidays: return "flag"
        case .more: return "ellipsis.circle"
        }
    }
    
    /// Loaded image with template rendering enabled for custom tinting
    public var image: UIImage? {
        if let asset = UIImage(named: assetImageName) {
            return asset.withRenderingMode(.alwaysTemplate)
        }
        if let fallback = UIImage(systemName: fallbackSystemImage) {
            return fallback.withRenderingMode(.alwaysTemplate)
        }
        return nil
    }
}
