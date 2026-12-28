//
//  PersonalDetailViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol PersonalDetailViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var personalDetail: PersonalDetailDisplayModel? { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadPersonalDetails()
}

// MARK: - Concrete Implementation

public final class PersonalDetailViewModel: PersonalDetailViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let screenTitle = "Personal Detail"
        public static let loadingMessage = "Loading personal details..."
        public static let fetchErrorTitle = "Unable to Load Profile"
        public static let emptyPlaceholder = "-"
    }

    // MARK: - Dependencies

    private let jobProfileService: EmployeeJobProfileServiceProtocol

    // MARK: - Public Properties

    public let screenTitle: String = Constants.screenTitle
    public let loadingMessage: String = Constants.loadingMessage

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var personalDetail: PersonalDetailDisplayModel? {
        didSet {
            onDataUpdated?()
        }
    }

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Initialization

    public init(
        jobProfileService: EmployeeJobProfileServiceProtocol = EmployeeJobProfileService(),
        initialData: EmployeeJobProfileData? = nil
    ) {
        self.jobProfileService = jobProfileService
        if let initialData = initialData {
            self.personalDetail = Self.mapToDisplayModel(initialData)
        }
    }

    // MARK: - Actions

    public func loadPersonalDetails() {
        guard !isLoading else { return }

        isLoading = true
        jobProfileService.fetchEmployeeJobProfile { [weak self] result in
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

    private func handleResponse(_ response: EmployeeJobProfileResponse) {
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

        personalDetail = Self.mapToDisplayModel(data)
    }

    public static func mapToDisplayModel(_ data: EmployeeJobProfileData) -> PersonalDetailDisplayModel {
        let name = resolveCombinedName(salutation: data.salutation, empName: data.empName)
        let designation = resolveDesignation(empCode: data.empCode, desiName: data.designationName)

        return PersonalDetailDisplayModel(
            name: name,
            designation: designation,
            jobType: cleanValue(data.jobType),
            fatherName: cleanValue(data.fatherName),
            motherName: cleanValue(data.motherName),
            dob: cleanValue(data.dob),
            maritalStatus: cleanValue(data.marriedStatus),
            spouseName: cleanValue(data.spouseName),
            dom: cleanValue(data.dom),
            employeeStatus: cleanValue(data.empStatus),
            aadhaarNumber: cleanValue(data.aadhaarCardNo),
            mobile: Constants.emptyPlaceholder,
            uanNumber: cleanValue(data.uanNumber),
            panNumber: cleanValue(data.panNo),
            email: cleanValue(data.emailID)
        )
    }

    private static func resolveCombinedName(salutation: String?, empName: String?) -> String {
        let cleanSalutation = trimmedNonEmpty(salutation)
        let cleanName = trimmedNonEmpty(empName)

        switch (cleanSalutation, cleanName) {
        case (let sal?, let name?):
            return "\(sal) \(name)"
        case (nil, let name?):
            return name
        case (let sal?, nil):
            return sal
        case (nil, nil):
            return Constants.emptyPlaceholder
        }
    }

    private static func resolveDesignation(empCode: String?, desiName: String?) -> String {
        let cleanCode = trimmedNonEmpty(empCode)
        let cleanDesi = trimmedNonEmpty(desiName)

        switch (cleanCode, cleanDesi) {
        case (let code?, let desi?):
            return "\(code) · \(desi)"
        case (nil, let desi?):
            return desi
        case (let code?, nil):
            return code
        case (nil, nil):
            return Constants.emptyPlaceholder
        }
    }

    private static func cleanValue(_ value: String?) -> String {
        return trimmedNonEmpty(value) ?? Constants.emptyPlaceholder
    }

    private static func trimmedNonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
