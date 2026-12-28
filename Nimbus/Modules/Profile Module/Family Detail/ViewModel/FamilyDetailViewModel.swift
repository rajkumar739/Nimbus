//
//  FamilyDetailViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol FamilyDetailViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var familyDetail: FamilyDetailDisplayModel? { get }
    var familyMembers: [FamilyDetailDisplayModel] { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadFamilyDetails()
}

// MARK: - Concrete Implementation

public final class FamilyDetailViewModel: FamilyDetailViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let screenTitle = "Family Detail"
        public static let loadingMessage = "Loading family details..."
        public static let fetchErrorTitle = "Unable to Load Family Details"
        public static let emptyPlaceholder = "-"
    }

    // MARK: - Dependencies

    private let familyService: EmployeeFamilyServiceProtocol

    // MARK: - Public Properties

    public let screenTitle: String = Constants.screenTitle
    public let loadingMessage: String = Constants.loadingMessage

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var familyMembers: [FamilyDetailDisplayModel] = []

    public private(set) var familyDetail: FamilyDetailDisplayModel? {
        didSet {
            onDataUpdated?()
        }
    }

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Initialization

    public init(familyService: EmployeeFamilyServiceProtocol = EmployeeFamilyService()) {
        self.familyService = familyService
    }

    // MARK: - Actions

    public func loadFamilyDetails() {
        guard !isLoading else { return }

        isLoading = true
        familyService.fetchEmployeeFamily { [weak self] result in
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

    private func handleResponse(_ response: EmployeeFamilyResponse) {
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

        let mapped = data.map(Self.mapToDisplayModel)
        familyMembers = mapped
        familyDetail = mapped.first
    }

    public static func mapToDisplayModel(_ data: EmployeeFamilyData) -> FamilyDetailDisplayModel {
        return FamilyDetailDisplayModel(
            nomineeName: cleanValue(data.nomineeName),
            dob: formatDate(data.dob),
            address: cleanValue(data.address),
            relationTo: cleanValue(data.relationTo),
            pfNominee: cleanValue(data.pfNominee),
            isDependent: cleanValue(data.isDependent),
            residingWith: cleanValue(data.residingWith)
        )
    }

    private static func cleanValue(_ value: String?) -> String {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return Constants.emptyPlaceholder
        }
        return trimmed
    }

    private static func formatDate(_ rawDate: String?) -> String {
        guard let trimmed = rawDate?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return Constants.emptyPlaceholder
        }

        let inputFormats = [
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ssXXXXX",
            "yyyy-MM-dd"
        ]

        let inputFormatter = DateFormatter()
        inputFormatter.locale = Locale(identifier: "en_US_POSIX")

        for format in inputFormats {
            inputFormatter.dateFormat = format
            if let date = inputFormatter.date(from: trimmed) {
                let outputFormatter = DateFormatter()
                outputFormatter.locale = Locale(identifier: "en_US_POSIX")
                outputFormatter.dateFormat = "dd MMM yyyy"
                return outputFormatter.string(from: date)
            }
        }

        return trimmed
    }
}
