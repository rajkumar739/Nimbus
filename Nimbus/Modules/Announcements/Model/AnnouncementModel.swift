//
//  AnnouncementModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 02/12/26.
//

import UIKit

/// Priority levels for company announcements with semantic badge styling.
public enum AnnouncementPriority {
    case high
    case medium
    case low
    
    public var title: String {
        switch self {
        case .high: return "High"
        case .medium: return "Medium"
        case .low: return "Low"
        }
    }
    
    public var textColor: UIColor {
        switch self {
        case .high: return AppColors.highText
        case .medium: return AppColors.amberText
        case .low: return AppColors.tealAccent
        }
    }
    
    public var backgroundColor: UIColor {
        switch self {
        case .high: return AppColors.highBackground
        case .medium: return AppColors.amberBackground
        case .low: return AppColors.tealTint
        }
    }
}

/// Represents a single announcement entry displayed in the Announcements list.
public struct AnnouncementItem {
    public let id: String
    public let title: String
    public let description: String
    public let department: String
    public let dateText: String
    public var isRead: Bool
    public let priority: AnnouncementPriority
    
    public var metaText: String {
        let statusText = isRead ? "Read" : "Unread"
        return "\(department) · \(dateText) · \(statusText)"
    }
    
    public init(
        id: String,
        title: String,
        description: String,
        department: String,
        dateText: String,
        isRead: Bool = true,
        priority: AnnouncementPriority
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.department = department
        self.dateText = dateText
        self.isRead = isRead
        self.priority = priority
    }
}
