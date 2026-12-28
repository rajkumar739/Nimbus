//
//  AnnouncementViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 02/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public protocol AnnouncementViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var onDataUpdated: (() -> Void)? { get set }
    
    func loadAnnouncements()
    func numberOfRows() -> Int
    func announcement(at indexPath: IndexPath) -> AnnouncementItem?
    func markAsRead(at indexPath: IndexPath)
}

// MARK: - Concrete Implementation

public final class AnnouncementViewModel: AnnouncementViewModelProtocol {
    
    // MARK: - Properties
    
    public let screenTitle: String = "Announcements"
    
    private var items: [AnnouncementItem] = [] {
        didSet {
            onDataUpdated?()
        }
    }
    
    public var onDataUpdated: (() -> Void)?
    
    // MARK: - Initialization
    
    public init() {}
    
    // MARK: - Data Loading
    
    public func loadAnnouncements() {
        items = [
            AnnouncementItem(
                id: "1",
                title: "Year-end performance reviews",
                description: "Review cycle opens 1 Dec. Please complete self-assessments by 12 Dec.",
                department: "HR",
                dateText: "24 Nov 2026",
                isRead: true,
                priority: .high
            ),
            AnnouncementItem(
                id: "2",
                title: "Office closed on 25 Dec",
                description: "The office stays closed for Christmas. Wishing everyone a restful break.",
                department: "MD",
                dateText: "22 Nov 2026",
                isRead: true,
                priority: .medium
            ),
            AnnouncementItem(
                id: "3",
                title: "New health insurance portal",
                description: "Download your e-card from the new insurance portal link on the intranet.",
                department: "HR",
                dateText: "18 Nov 2026",
                isRead: true,
                priority: .low
            )
        ]
    }
    
    // MARK: - Table Helpers
    
    public func numberOfRows() -> Int {
        return items.count
    }
    
    public func announcement(at indexPath: IndexPath) -> AnnouncementItem? {
        guard indexPath.row >= 0, indexPath.row < items.count else { return nil }
        return items[indexPath.row]
    }
    
    public func markAsRead(at indexPath: IndexPath) {
        guard indexPath.row >= 0, indexPath.row < items.count else { return }
        guard !items[indexPath.row].isRead else { return }
        items[indexPath.row].isRead = true
    }
}
