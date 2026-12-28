//
//  RequestDetailModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 04/12/26.
//

import Foundation

// MARK: - Approval Chain Step

public struct RequestApprovalChainStep {
    public let stepNumber: String
    public let title: String
    public let subtitle: String
    public let state: ApprovalStepState
}

// MARK: - Request Detail Item

public struct RequestDetailItem {
    public let id: String
    public let requesterTitle: String
    public let status: RegularizationStatus
    public let recordedTimeText: String
    public let requestedTimeText: String
    public let reason: String
    public let steps: [RequestApprovalChainStep]
    
    public var reasonDisplayText: String {
        return "Reason: \(reason)"
    }
}
