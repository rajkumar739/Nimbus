//
//  ProfessionalDetailViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol ProfessionalDetailViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var professionalDetail: ProfessionalDetailDisplayModel? { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadProfessionalDetails()
}

// MARK: - Concrete Implementation

public final class ProfessionalDetailViewModel: ProfessionalDetailViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let screenTitle = "Professional Detail"
        public static let loadingMessage = "Loading professional details..."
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

    public private(set) var professionalDetail: ProfessionalDetailDisplayModel? {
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
            self.professionalDetail = Self.mapToDisplayModel(initialData)
        }
    }

    // MARK: - Actions

    public func loadProfessionalDetails() {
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

        professionalDetail = Self.mapToDisplayModel(data)
    }

    public static func mapToDisplayModel(_ data: EmployeeJobProfileData) -> ProfessionalDetailDisplayModel {
        let esiZoneText: String
        if let zoneCode = data.zoneCode, zoneCode > 0 {
            esiZoneText = String(zoneCode)
        } else {
            esiZoneText = Constants.emptyPlaceholder
        }

        return ProfessionalDetailDisplayModel(
            clientName: cleanValue(data.clientName),
            unitName: cleanValue(data.unitName),
            branchName: cleanValue(data.branchName),
            zonalOffice: cleanValue(data.zonalOffice),
            employeeType: cleanValue(data.categoryName),
            department: cleanValue(data.deptName),
            designation: cleanValue(data.designationName),
            band: cleanValue(data.empCatCode),
            gradeLevel: cleanValue(data.gLevelName),
            jobType: cleanValue(data.jobType),
            pfMembershipDate: cleanValue(data.pfMemDate),
            esiZone: esiZoneText,
            esiMembershipDate: cleanValue(data.esiMemDate),
            pfNumber: cleanValue(data.pfNo),
            esiNumber: cleanValue(data.esiNo)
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
