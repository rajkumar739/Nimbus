//
//  LeaveBalanceViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public protocol LeaveBalanceViewModelProtocol: AnyObject {
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var hasLoadedData: Bool { get }
    var leaveCards: [LeaveBalanceCardItem] { get }
    var approverName: String? { get }
    var approverImageURL: String? { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadLeaveBalances()
    func numberOfItems() -> Int
    func item(at indexPath: IndexPath) -> LeaveBalanceCardItem?
}

public extension LeaveBalanceViewModelProtocol {
    var approverName: String? { nil }
    var approverImageURL: String? { nil }
}

// MARK: - Concrete Implementation

public final class LeaveBalanceViewModel: LeaveBalanceViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let loadingMessage = "Loading leave balances..."
        public static let fetchErrorTitle = "Unable to Load Leave Balances"
    }

    private struct LeaveCardDefinition {
        let title: String
        let iconName: String
        let valueProvider: (EmployeeLeaveData) -> Double?
    }

    // Order matches the 7 leave balance cards: EL, CL, COL, PL, ML, RL, AL.
    private static let cardDefinitions: [LeaveCardDefinition] = [
        LeaveCardDefinition(title: "Earned leave", iconName: "earned-leave", valueProvider: { $0.el }),
        LeaveCardDefinition(title: "Casual leave", iconName: "casual-leave", valueProvider: { $0.cl }),
        LeaveCardDefinition(title: "CompOFF leave", iconName: "comp-off-leave", valueProvider: { $0.compOff }),
        LeaveCardDefinition(title: "Paternity Leave", iconName: "paternity-leave", valueProvider: { $0.pl }),
        LeaveCardDefinition(title: "Maternity leave", iconName: "maternity-leave", valueProvider: { $0.ml }),
        LeaveCardDefinition(title: "Restricted leave", iconName: "restricted-leave", valueProvider: { $0.rh }),
        LeaveCardDefinition(title: "Accumulate leave", iconName: "accumulate-leave", valueProvider: { $0.al })
    ]

    private static let balanceFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    // MARK: - Dependencies

    private let leaveService: LeaveServiceProtocol

    // MARK: - Public Properties

    public let loadingMessage: String = Constants.loadingMessage

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var hasLoadedData: Bool = false
    public private(set) var leaveCards: [LeaveBalanceCardItem] = LeaveBalanceViewModel.defaultLeaveCards()
    public private(set) var approverName: String?
    public private(set) var approverImageURL: String?

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Initialization

    public init(leaveService: LeaveServiceProtocol = LeaveService()) {
        self.leaveService = leaveService
    }

    // MARK: - Actions

    public func loadLeaveBalances() {
        guard !isLoading else { return }

        isLoading = true
        leaveService.getEmployeeLeave { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                self.handleResponse(response)

            case .failure(let error):
                guard !error.isAuthenticationFailure else { return }
                self.onErrorOccurred?(
                    Constants.fetchErrorTitle,
                    error.localizedDescription
                )
            }
        }
    }

    // MARK: - Collection Helpers

    public func numberOfItems() -> Int {
        return leaveCards.count
    }

    public func item(at indexPath: IndexPath) -> LeaveBalanceCardItem? {
        guard leaveCards.indices.contains(indexPath.item) else { return nil }
        return leaveCards[indexPath.item]
    }

    // MARK: - Mapping Helpers

    private func handleResponse(_ response: EmployeeLeaveResponse) {
        guard response.isBusinessSuccess else {
            let message = response.resolvedMessage ?? AppConstants.Strings.generalError
            onErrorOccurred?(Constants.fetchErrorTitle, message)
            return
        }

        guard let data = response.data else {
            onErrorOccurred?(
                Constants.fetchErrorTitle,
                response.resolvedMessage ?? AppConstants.Strings.generalError
            )
            return
        }

        hasLoadedData = true
        let trimmedApproverName = data.approverName?.trimmingCharacters(in: .whitespacesAndNewlines)
        approverName = (trimmedApproverName?.isEmpty == false) ? trimmedApproverName : nil
        let trimmedAppImg = data.appImg?.trimmingCharacters(in: .whitespacesAndNewlines)
        approverImageURL = (trimmedAppImg?.isEmpty == false) ? trimmedAppImg : nil
        leaveCards = Self.mapLeaveCards(from: data)
        onDataUpdated?()
    }

    public static func defaultLeaveCards() -> [LeaveBalanceCardItem] {
        return cardDefinitions.map { definition in
            LeaveBalanceCardItem(
                title: definition.title,
                balance: "0",iconName: definition.iconName)
        }
    }

    public static func mapLeaveCards(from data: EmployeeLeaveData) -> [LeaveBalanceCardItem] {
        return cardDefinitions.map { definition in
            LeaveBalanceCardItem(
                title: definition.title,
                balance: formatBalance(definition.valueProvider(data)),
                iconName: definition.iconName
            )
        }
    }

    public static func formatBalance(_ value: Double?) -> String {
        guard let value = value, value.isFinite else {
            return "0"
        }
        let normalized = (value == 0) ? 0 : value
        return balanceFormatter.string(from: NSNumber(value: normalized)) ?? "0"
    }
}
