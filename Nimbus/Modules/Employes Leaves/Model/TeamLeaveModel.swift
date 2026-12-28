//
//  TeamLeaveModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import UIKit

/// Semantic avatar background tones for team leave cards.
public enum TeamAvatarTone {
    case berry
    case indigo
    case burntOrange
    
    var backgroundColor: UIColor {
        switch self {
        case .berry:
            return UIColor(hex: "#C81E68")
        case .indigo:
            return AppColors.royalBlue
        case .burntOrange:
            return UIColor(hex: "#C2410C")
        }
    }
}

/// Represents a single approved leave entry for a team member.
public struct TeamLeaveEntry {
    public let employeeName: String
    public let initials: String
    public let departmentRole: String
    public let dateRangeText: String
    public let leaveType: String
    public let avatarTone: TeamAvatarTone
}

/// Represents a day section in the team leave schedule.
public struct TeamLeaveDaySection {
    public let dayTitle: String
    public let entries: [TeamLeaveEntry]
    public let emptyMessage: String
    
    public var isEmptyDay: Bool {
        return entries.isEmpty
    }
    
    public init(dayTitle: String, entries: [TeamLeaveEntry], emptyMessage: String = "Everyone is in") {
        self.dayTitle = dayTitle
        self.entries = entries
        self.emptyMessage = emptyMessage
    }
}
