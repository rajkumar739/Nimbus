//
//  UpdateUnitViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol UpdateUnitViewModelProtocol: AnyObject {
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var matchedUnit: UnitDetails? { get }

    // Bindings
    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onUnitFound: ((UnitDetails) -> Void)? { get set }
    var onUnitCleared: (() -> Void)? { get set }
    var onUnitLocationUpdated: ((String) -> Void)? { get set }
    var onErrorOccurred: ((String, String, Bool) -> Void)? { get set }

    // Actions
    func updateEnteredUnitCode(_ code: String)
    func verifyUnit(code: String)
    func updateUnitLocation(with locationInfo: CurrentLocationInfo)
}

// MARK: - Concrete Implementation

public final class UpdateUnitViewModel: UpdateUnitViewModelProtocol {

    // MARK: - Dependencies

    private let unitService: UnitServiceProtocol
    private let sessionManager: SessionManagerProtocol

    // MARK: - State

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var loadingMessage: String = AppConstants.Strings.unitLoading
    public private(set) var matchedUnit: UnitDetails?

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onUnitFound: ((UnitDetails) -> Void)?
    public var onUnitCleared: (() -> Void)?
    public var onUnitLocationUpdated: ((String) -> Void)?
    public var onErrorOccurred: ((String, String, Bool) -> Void)?

    // MARK: - Initialization

    public init(
        unitService: UnitServiceProtocol = UnitService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        self.unitService = unitService
        self.sessionManager = sessionManager
    }

    // MARK: - Actions

    public func updateEnteredUnitCode(_ code: String) {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || (matchedUnit != nil && matchedUnit?.trimmedUnitCode.caseInsensitiveCompare(trimmed) != .orderedSame) {
            matchedUnit = nil
            onUnitCleared?()
        }
    }

    public func verifyUnit(code: String) {
        guard !isLoading else { return }

        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCode.isEmpty else {
            matchedUnit = nil
            onUnitCleared?()
            onErrorOccurred?(
                AppConstants.Strings.unitCodeRequiredTitle,
                AppConstants.Strings.unitCodeRequiredMessage,
                false
            )
            return
        }

        loadingMessage = AppConstants.Strings.unitLoading
        isLoading = true

        unitService.fetchUnits(unitCode: trimmedCode) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                self.handleUnitListResponse(response, enteredCode: trimmedCode)

            case .failure(let error):
                self.matchedUnit = nil
                self.onUnitCleared?()
                self.handleServiceFailure(error, defaultErrorTitle: AppConstants.Strings.unitFetchFailedTitle)
            }
        }
    }

    public func updateUnitLocation(with locationInfo: CurrentLocationInfo) {
        guard !isLoading else { return }

        guard let unit = matchedUnit, !unit.trimmedUnitCode.isEmpty else {
            onErrorOccurred?(
                AppConstants.Strings.unitLocationUpdateFailedTitle,
                AppConstants.Strings.unitVerifyRequiredMessage,
                false
            )
            return
        }

        let trimmedAddress = locationInfo.address?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedLocation = (trimmedAddress?.isEmpty == false)
            ? trimmedAddress!
            : locationInfo.formattedCoordinates

        let request = UpdateUnitLocationRequest(
            unitCode: unit.trimmedUnitCode,
            latitude: locationInfo.latitude,
            longitude: locationInfo.longitude,
            location: resolvedLocation
        )

        loadingMessage = AppConstants.Strings.unitLocationUpdating
        isLoading = true

        unitService.updateUnitLocation(request: request) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false

            switch result {
            case .success(let response):
                self.handleUpdateUnitLocationResponse(response, unit: unit, locationInfo: locationInfo)

            case .failure(let error):
                self.handleServiceFailure(error, defaultErrorTitle: AppConstants.Strings.unitLocationUpdateFailedTitle)
            }
        }
    }

    // MARK: - Private Helpers

    private func handleServiceFailure(_ error: NetworkError, defaultErrorTitle: String) {
        if error.isAuthenticationFailure {
            sessionManager.clearSession()
            onErrorOccurred?(
                AppConstants.Strings.sessionExpiredTitle,
                error.localizedDescription,
                true
            )
        } else {
            onErrorOccurred?(
                defaultErrorTitle,
                error.localizedDescription,
                false
            )
        }
    }

    private func handleUpdateUnitLocationResponse(
        _ response: UpdateUnitLocationResponse,
        unit: UnitDetails,
        locationInfo: CurrentLocationInfo
    ) {
        guard response.isBusinessSuccess else {
            let message = response.resolvedMessage ?? AppConstants.Strings.generalError
            onErrorOccurred?(AppConstants.Strings.unitLocationUpdateFailedTitle, message, false)
            return
        }

        let updatedUnit = UnitDetails(
            unitCode: unit.unitCode,
            unitName: unit.unitName,
            latitude: locationInfo.latitude,
            longitude: locationInfo.longitude
        )
        matchedUnit = updatedUnit
        onUnitFound?(updatedUnit)

        let successMessage = response.resolvedMessage ?? AppConstants.Strings.unitLocationUpdateSuccessMessage
        onUnitLocationUpdated?(successMessage)
    }

    private func handleUnitListResponse(_ response: UnitListResponse, enteredCode: String) {
        guard response.isBusinessSuccess else {
            matchedUnit = nil
            onUnitCleared?()
            let message = response.resolvedMessage ?? AppConstants.Strings.generalError
            onErrorOccurred?(AppConstants.Strings.unitFetchFailedTitle, message, false)
            return
        }

        let units = response.data ?? []
        let matched = units.first(where: {
            $0.trimmedUnitCode.caseInsensitiveCompare(enteredCode) == .orderedSame
        }) ?? (units.count == 1 ? units.first : nil)

        guard let unit = matched else {
            matchedUnit = nil
            onUnitCleared?()
            onErrorOccurred?(
                AppConstants.Strings.unitNotFoundTitle,
                "No unit found for unit code \"\(enteredCode)\".",
                false
            )
            return
        }

        matchedUnit = unit
        onUnitFound?(unit)
    }
}
