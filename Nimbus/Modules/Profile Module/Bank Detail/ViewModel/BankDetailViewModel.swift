//
//  BankDetailViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol BankDetailViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var bankDetail: BankDetailDisplayModel? { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadBankDetails()
}

// MARK: - Concrete Implementation

public final class BankDetailViewModel: BankDetailViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let screenTitle = "Bank Detail"
        public static let loadingMessage = "Loading bank details..."
        public static let fetchErrorTitle = "Unable to Load Bank Details"
        public static let emptyPlaceholder = "-"
    }

    // MARK: - Dependencies

    private let bankDetailsService: EmployeeBankDetailsServiceProtocol

    // MARK: - Public Properties

    public let screenTitle: String = Constants.screenTitle
    public let loadingMessage: String = Constants.loadingMessage

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var bankDetail: BankDetailDisplayModel? {
        didSet {
            onDataUpdated?()
        }
    }

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Initialization

    public init(bankDetailsService: EmployeeBankDetailsServiceProtocol = EmployeeBankDetailsService()) {
        self.bankDetailsService = bankDetailsService
    }

    // MARK: - Actions

    public func loadBankDetails() {
        guard !isLoading else { return }

        isLoading = true
        bankDetailsService.fetchEmployeeBankDetails { [weak self] result in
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

    // MARK: - Mapping Helpers

    private func handleResponse(_ response: EmployeeBankDetailsResponse) {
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

        bankDetail = Self.mapToDisplayModel(data)
    }

    public static func mapToDisplayModel(_ data: EmployeeBankDetailsData) -> BankDetailDisplayModel {
        return BankDetailDisplayModel(
            payMode: cleanValue(data.payMode),
            bankName: cleanValue(data.bankName),
            accountNumber: cleanValue(data.accountNumber),
            ifscCode: cleanValue(data.ifscCode)
        )
    }

    private static func cleanValue(_ value: String?) -> String {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return Constants.emptyPlaceholder
        }
        return trimmed
    }
}
