//
//  TeamLeaveViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public protocol TeamLeaveViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var weekSubtitle: String { get }
    var onDataUpdated: (() -> Void)? { get set }
    
    func loadTeamLeaves()
    func numberOfSections() -> Int
    func numberOfRows(in section: Int) -> Int
    func sectionTitle(at section: Int) -> String
    func isEmptyDay(section: Int) -> Bool
    func emptyMessage(for section: Int) -> String
    func entry(at indexPath: IndexPath) -> TeamLeaveEntry?
}

// MARK: - Concrete Implementation

public final class TeamLeaveViewModel: TeamLeaveViewModelProtocol {
    
    // MARK: - Properties
    
    public let screenTitle: String = "Who's off this week"
    public let weekSubtitle: String = "Week of 23 – 27 Nov · approved leave only"
    
    private var sections: [TeamLeaveDaySection] = [] {
        didSet {
            onDataUpdated?()
        }
    }
    
    public var onDataUpdated: (() -> Void)?
    
    // MARK: - Initialization
    
    public init() {}
    
    // MARK: - Data Loading
    
    public func loadTeamLeaves() {
        sections = [
            TeamLeaveDaySection(
                dayTitle: "Mon 23 Nov",
                entries: [],
                emptyMessage: "Everyone is in"
            ),
            TeamLeaveDaySection(
                dayTitle: "Tue 24 Nov",
                entries: [
                    TeamLeaveEntry(
                        employeeName: "Guru Prasad - 40011",
                        initials: "GP",
                        departmentRole: "Engineering · QA Lead",
                        dateRangeText: "24 – 24 Nov",
                        leaveType: "Casual Leave",
                        avatarTone: .berry
                    )
                ]
            ),
            TeamLeaveDaySection(
                dayTitle: "Wed 25 Nov",
                entries: [
                    TeamLeaveEntry(
                        employeeName: "Sneha Iyer - 40011",
                        initials: "SI",
                        departmentRole: "HR · Executive",
                        dateRangeText: "25 – 26 Nov",
                        leaveType: "Casual Leave",
                        avatarTone: .indigo
                    ),
                    TeamLeaveEntry(
                        employeeName: "Karan Shah - 40011",
                        initials: "KS",
                        departmentRole: "Engineering · Developer",
                        dateRangeText: "25 Nov, 2 hrs",
                        leaveType: "Short Leave",
                        avatarTone: .burntOrange
                    )
                ]
            ),
            TeamLeaveDaySection(
                dayTitle: "Thu 26 Nov",
                entries: [
                    TeamLeaveEntry(
                        employeeName: "Sneha Iyer - 40011",
                        initials: "SI",
                        departmentRole: "HR · Executive",
                        dateRangeText: "25 – 26 Nov",
                        leaveType: "Casual Leave",
                        avatarTone: .indigo
                    )
                ]
            )
        ]
    }
    
    // MARK: - Table Helpers
    
    public func numberOfSections() -> Int {
        return sections.count
    }
    
    public func numberOfRows(in section: Int) -> Int {
        guard section < sections.count else { return 0 }
        let daySection = sections[section]
        return daySection.isEmptyDay ? 1 : daySection.entries.count
    }
    
    public func sectionTitle(at section: Int) -> String {
        guard section < sections.count else { return "" }
        return sections[section].dayTitle
    }
    
    public func isEmptyDay(section: Int) -> Bool {
        guard section < sections.count else { return false }
        return sections[section].isEmptyDay
    }
    
    public func emptyMessage(for section: Int) -> String {
        guard section < sections.count else { return "" }
        return sections[section].emptyMessage
    }
    
    public func entry(at indexPath: IndexPath) -> TeamLeaveEntry? {
        guard indexPath.section < sections.count else { return nil }
        let entries = sections[indexPath.section].entries
        guard indexPath.row < entries.count else { return nil }
        return entries[indexPath.row]
    }
}
