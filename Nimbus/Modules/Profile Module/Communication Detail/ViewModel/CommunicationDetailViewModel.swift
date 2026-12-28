//
//  CommunicationDetailViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol CommunicationDetailViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var communicationDetail: CommunicationDetailDisplayModel? { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadCommunicationDetails()
}

// MARK: - Concrete Implementation

public final class CommunicationDetailViewModel: CommunicationDetailViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let screenTitle = "Communication Detail"
        public static let loadingMessage = "Loading communication details..."
        public static let fetchErrorTitle = "Unable to Load Communication Details"
        public static let emptyPlaceholder = "-"
    }

    // MARK: - Dependencies

    private let communicationService: EmployeeCommunicationServiceProtocol

    // MARK: - Public Properties

    public let screenTitle: String = Constants.screenTitle
    public let loadingMessage: String = Constants.loadingMessage

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var communicationDetail: CommunicationDetailDisplayModel? {
        didSet {
            onDataUpdated?()
        }
    }

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Initialization

    public init(communicationService: EmployeeCommunicationServiceProtocol = EmployeeCommunicationService()) {
        self.communicationService = communicationService
    }

    // MARK: - Actions

    public func loadCommunicationDetails() {
        guard !isLoading else { return }

        isLoading = true
        communicationService.fetchEmployeeCommunication { [weak self] result in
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

    private func handleResponse(_ response: EmployeeCommunicationResponse) {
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

        communicationDetail = Self.mapToDisplayModel(data)
    }

    public static func mapToDisplayModel(_ data: EmployeeCommunicationData) -> CommunicationDetailDisplayModel {
        return CommunicationDetailDisplayModel(
            presentVillage: cleanValue(data.doorNo1),
            presentStreet: cleanValue(data.streetName1),
            presentPoliceStation: cleanValue(data.areaName1),
            presentTehsil: cleanValue(data.tehsil1),
            presentDistrict: cleanValue(data.district1),
            presentState: cleanValue(data.state1),
            presentPinCode: cleanValue(data.pin1),
            presentNRS: Constants.emptyPlaceholder,
            presentTQ: Constants.emptyPlaceholder,
            permanentVillage: cleanValue(data.village),
            permanentStreet: cleanValue(data.po),
            permanentPoliceStation: cleanValue(data.ps),
            permanentTehsil: cleanValue(data.tehsil),
            permanentDistrict: cleanValue(data.dist),
            permanentState: cleanValue(data.state),
            permanentPinCode: cleanValue(data.pin),
            permanentNRS: cleanValue(data.nrs),
            permanentTQ: Constants.emptyPlaceholder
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
