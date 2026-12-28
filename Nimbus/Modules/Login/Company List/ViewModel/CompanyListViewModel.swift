//
//  CompanyListViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol CompanyListViewModelProtocol: AnyObject {
    var companies: [LoginCompany] { get }
    var selectedCompanyID: Int? { get set }
    var welcomeName: String? { get }
    var isLoading: Bool { get }

    // Bindings
    var onCompaniesUpdated: (([LoginCompany]) -> Void)? { get set }
    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onCompanySelectionSuccess: ((LoginCompany, CompanyDatabaseResponse) -> Void)? { get set }
    var onErrorOccurred: ((String, String, Bool) -> Void)? { get set }

    // Actions
    func configure(with loginResponse: LoginResponse)
    func configure(companies: [LoginCompany], selectedCompanyID: Int?)
    func selectCompany(at index: Int)
    func selectCompany(_ company: LoginCompany)
}

// MARK: - Concrete Implementation

public final class CompanyListViewModel: CompanyListViewModelProtocol {

    // MARK: - Dependencies

    private let companySelectionService: CompanySelectionServiceProtocol
    private let sessionManager: SessionManagerProtocol

    // MARK: - State

    private var loginResponse: LoginResponse?

    public private(set) var companies: [LoginCompany] = [] {
        didSet {
            onCompaniesUpdated?(companies)
        }
    }

    public var selectedCompanyID: Int?

    public var welcomeName: String? {
        let name = (loginResponse?.data?.firstName ?? sessionManager.employeeName)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (name?.isEmpty == false) ? name : nil
    }

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    // MARK: - Bindings

    public var onCompaniesUpdated: (([LoginCompany]) -> Void)?
    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onCompanySelectionSuccess: ((LoginCompany, CompanyDatabaseResponse) -> Void)?
    public var onErrorOccurred: ((String, String, Bool) -> Void)?

    // MARK: - Initialization

    public init(
        companySelectionService: CompanySelectionServiceProtocol = CompanySelectionService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        self.companySelectionService = companySelectionService
        self.sessionManager = sessionManager
    }

    // MARK: - Configuration

    public func configure(with loginResponse: LoginResponse) {
        self.loginResponse = loginResponse
        if selectedCompanyID == nil {
            selectedCompanyID = loginResponse.data?.compID ?? sessionManager.compID
        }
        companies = loginResponse.resolvedCompanies
    }

    public func configure(companies: [LoginCompany], selectedCompanyID: Int? = nil) {
        if let selectedCompanyID = selectedCompanyID {
            self.selectedCompanyID = selectedCompanyID
        }
        self.companies = companies
    }

    // MARK: - Selection & API Execution

    public func selectCompany(at index: Int) {
        guard companies.indices.contains(index) else { return }
        selectCompany(companies[index])
    }

    public func selectCompany(_ company: LoginCompany) {
        guard !isLoading else { return }

        guard let compID = company.compID else {
            onErrorOccurred?(
                AppConstants.Strings.companySelectionFailedTitle,
                AppConstants.Strings.companySelectionMissingCompanyID,
                false
            )
            return
        }

        guard let empCode = resolveEmployeeCode() else {
            onErrorOccurred?(
                AppConstants.Strings.companySelectionFailedTitle,
                AppConstants.Strings.companySelectionMissingEmpCode,
                true
            )
            return
        }

        let previousSelectedCompanyID = selectedCompanyID
        selectedCompanyID = compID
        onCompaniesUpdated?(companies)
        isLoading = true

        let request = CompanyDatabaseRequest(compID: compID, empCode: empCode)
        companySelectionService.selectCompany(request: request) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let response):
                self.handleSuccessResponse(
                    response,
                    selectedCompany: company,
                    requestedCompID: compID,
                    requestedEmpCode: empCode,
                    previousSelectedCompanyID: previousSelectedCompanyID
                )

            case .failure(let error):
                self.selectedCompanyID = previousSelectedCompanyID
                self.onCompaniesUpdated?(self.companies)
                self.isLoading = false

                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onErrorOccurred?(
                        AppConstants.Strings.sessionExpiredTitle,
                        error.localizedDescription,
                        true
                    )
                } else {
                    self.onErrorOccurred?(
                        AppConstants.Strings.companySelectionFailedTitle,
                        error.localizedDescription,
                        false
                    )
                }
            }
        }
    }

    // MARK: - Private Helpers

    private func handleSuccessResponse(
        _ response: CompanyDatabaseResponse,
        selectedCompany: LoginCompany,
        requestedCompID: Int,
        requestedEmpCode: String,
        previousSelectedCompanyID: Int?
    ) {
        guard response.isBusinessSuccess else {
            selectedCompanyID = previousSelectedCompanyID
            onCompaniesUpdated?(companies)
            isLoading = false
            let message = response.resolvedMessage ?? AppConstants.Strings.generalError
            onErrorOccurred?(AppConstants.Strings.companySelectionFailedTitle, message, false)
            return
        }

        guard let token = response.resolvedToken else {
            selectedCompanyID = previousSelectedCompanyID
            onCompaniesUpdated?(companies)
            isLoading = false
            let message = response.resolvedMessage ?? AppConstants.Strings.companySelectionMissingToken
            onErrorOccurred?(AppConstants.Strings.companySelectionFailedTitle, message, false)
            return
        }

        let resolvedCompID = response.resolvedCompID(fallback: requestedCompID)
        let resolvedCompName = response.resolvedCompName(fallback: selectedCompany.companyName)
        let resolvedEmpCode = response.resolvedEmpCode(fallback: requestedEmpCode)
        let resolvedUserID = response.resolvedUserID(
            fallback: loginResponse?.data?.userID ?? loginResponse?.user?.userId ?? sessionManager.userID
        )

        let session = CompanySession(
            compID: resolvedCompID,
            compName: resolvedCompName,
            empCode: resolvedEmpCode,
            userID: resolvedUserID,
            employeeName: response.data?.firstName ?? loginResponse?.data?.firstName ?? sessionManager.employeeName,
            gender: response.data?.gender ?? loginResponse?.data?.gender ?? sessionManager.gender,
            employeeRole: response.data?.type ?? loginResponse?.data?.type ?? sessionManager.employeeRole,
            branchCode: response.data?.branchCode ?? loginResponse?.data?.branchCode ?? sessionManager.branchCode,
            regionCode: response.data?.regionCode ?? loginResponse?.data?.regionCode ?? sessionManager.regionCode,
            compLogo: response.data?.compLogo ?? loginResponse?.data?.compLogo ?? sessionManager.compLogo,
            essModuleAccess: response.data?.essModuleAccess ?? loginResponse?.data?.essModuleAccess ?? sessionManager.essModuleAccess,
            unitCode: response.resolvedUnitCode,
            unitLatitude: response.resolvedLatitude,
            unitLongitude: response.resolvedLongitude,
            unitLocation: response.resolvedLocation,
            faceID: response.resolvedFaceID ?? sessionManager.faceID,
            tokenExpiresAt: response.resolvedExpirationDate
        )

        // Persist JWT token in Keychain and company session details before navigating.
        sessionManager.saveCompanySession(
            token: token,
            refreshToken: response.resolvedRefreshToken,
            session: session
        )

        selectedCompanyID = resolvedCompID
        onCompaniesUpdated?(companies)
        isLoading = false
        onCompanySelectionSuccess?(selectedCompany, response)
    }

    private func resolveEmployeeCode() -> String? {
        let candidates = [
            loginResponse?.data?.empCode,
            sessionManager.empCode,
            loginResponse?.data?.userID,
            sessionManager.userID
        ]
        return candidates
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}
