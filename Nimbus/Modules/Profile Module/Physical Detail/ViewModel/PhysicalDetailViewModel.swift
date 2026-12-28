//
//  PhysicalDetailViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol PhysicalDetailViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var physicalDetail: PhysicalDetailDisplayModel? { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadPhysicalDetails()
}

// MARK: - Concrete Implementation

public final class PhysicalDetailViewModel: PhysicalDetailViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let screenTitle = "Physical Detail"
        public static let loadingMessage = "Loading physical details..."
        public static let fetchErrorTitle = "Unable to Load Physical Details"
        public static let emptyPlaceholder = "-"
    }

    // MARK: - Dependencies

    private let physicalDetailsService: EmployeePhysicalDetailsServiceProtocol

    // MARK: - Public Properties

    public let screenTitle: String = Constants.screenTitle
    public let loadingMessage: String = Constants.loadingMessage

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var physicalDetail: PhysicalDetailDisplayModel? {
        didSet {
            onDataUpdated?()
        }
    }

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Initialization

    public init(physicalDetailsService: EmployeePhysicalDetailsServiceProtocol = EmployeePhysicalDetailsService()) {
        self.physicalDetailsService = physicalDetailsService
    }

    // MARK: - Actions

    public func loadPhysicalDetails() {
        guard !isLoading else { return }

        isLoading = true
        physicalDetailsService.fetchEmployeePhysicalDetails { [weak self] result in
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

    private func handleResponse(_ response: EmployeePhysicalDetailsResponse) {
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

        physicalDetail = Self.mapToDisplayModel(data)
    }

    public static func mapToDisplayModel(_ data: EmployeePhysicalDetailsData) -> PhysicalDetailDisplayModel {
        return PhysicalDetailDisplayModel(
            height: cleanValue(data.height),
            weight: cleanValue(data.weight),
            bloodGroup: cleanValue(data.bloodGroup),
            medicalHistory: cleanValue(data.medicalHistory)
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
