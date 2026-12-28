//
//  RequestDetailViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public protocol RequestDetailViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var detailItem: RequestDetailItem? { get }
    var onDataUpdated: (() -> Void)? { get set }
    
    func loadDetails()
}

// MARK: - Concrete Implementation

public final class RequestDetailViewModel: RequestDetailViewModelProtocol {
    
    // MARK: - Properties
    
    public let screenTitle: String = "Request details"
    
    public private(set) var detailItem: RequestDetailItem? {
        didSet {
            onDataUpdated?()
        }
    }
    
    public var onDataUpdated: (() -> Void)?
    
    private let initialItem: RequestDetailItem?
    
    // MARK: - Initialization
    
    public init(item: RequestDetailItem? = nil) {
        self.initialItem = item
    }
    
    // MARK: - Data Loading
    
    public func loadDetails() {
        if let initialItem = initialItem {
            detailItem = initialItem
            return
        }
        
        detailItem = RequestDetailItem(
            id: "MYREG-103",
            requesterTitle: "You",
            status: .rejected,
            recordedTimeText: "09:30 – 18:30",
            requestedTimeText: "09:30 – 18:30",
            reason: "Traffic delay",
            steps: [
                RequestApprovalChainStep(
                    stepNumber: "1",
                    title: "Team Lead · Kavya Menon",
                    subtitle: "Approved",
                    state: .completed
                ),
                RequestApprovalChainStep(
                    stepNumber: "2",
                    title: "Manager · Sameer Joshi",
                    subtitle: "Rejected · Please attach manager approval email.",
                    state: .rejected
                ),
                RequestApprovalChainStep(
                    stepNumber: "3",
                    title: "HR · Priya Nair",
                    subtitle: "Not yet reached",
                    state: .upcoming
                ),
                RequestApprovalChainStep(
                    stepNumber: "4",
                    title: "CEO · Arjun Kapoor",
                    subtitle: "Only if escalated",
                    state: .upcoming
                )
            ]
        )
    }
}
