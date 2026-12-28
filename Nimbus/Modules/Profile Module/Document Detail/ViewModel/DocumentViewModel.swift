//
//  DocumentViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol DocumentViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var authorizationItems: [PersonalAuthorizationItem] { get }
    var attachmentItems: [DocumentAttachmentItem] { get }

    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadDocuments()
}

// MARK: - Concrete Implementation

public final class DocumentViewModel: DocumentViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let screenTitle = "Document Detail"
        public static let loadingMessage = "Loading documents..."
        public static let fetchErrorTitle = "Unable to Load Documents"
        public static let emptyPlaceholder = "-"
    }

    // MARK: - Dependencies

    private let identificationService: EmployeeIdentificationServiceProtocol

    // MARK: - Public Properties

    public let screenTitle: String = Constants.screenTitle
    public let loadingMessage: String = Constants.loadingMessage

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }

    public private(set) var authorizationItems: [PersonalAuthorizationItem] = DocumentViewModel.defaultAuthorizationItems()
    public private(set) var attachmentItems: [DocumentAttachmentItem] = []

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Initialization

    public init(identificationService: EmployeeIdentificationServiceProtocol = EmployeeIdentificationService()) {
        self.identificationService = identificationService
    }

    // MARK: - Actions

    public func loadDocuments() {
        guard !isLoading else { return }

        isLoading = true
        identificationService.fetchEmployeeIdentification { [weak self] result in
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

    private func handleResponse(_ response: EmployeeIdentificationResponse) {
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

        authorizationItems = Self.mapAuthorizationItems(from: data)
        attachmentItems = Self.mapAttachmentItems(from: data)
        onDataUpdated?()
    }

    public static func mapAuthorizationItems(from data: EmployeeIdentificationData) -> [PersonalAuthorizationItem] {
        return [
            PersonalAuthorizationItem(
                title: "Photo",
                symbolName: "person.fill",
                showsInfo: false,
                infoMessage: nil,
                imageURL: cleanOptionalValue(data.empPhotoUrl)
            ),
            PersonalAuthorizationItem(
                title: "Signature",
                symbolName: "signature",
                showsInfo: false,
                infoMessage: nil,
                imageURL: cleanOptionalValue(data.handImpressionUrl)
            ),
//            PersonalAuthorizationItem(
//                title: "L Fingerprint",
//                symbolName: "touchid",
//                showsInfo: true,
//                infoMessage: "Left thumb fingerprint captured for employee verification.",
//                imageURL: nil
//            ),
//            PersonalAuthorizationItem(
//                title: "R Fingerprint",
//                symbolName: "touchid",
//                showsInfo: true,
//                infoMessage: "Right thumb fingerprint captured for employee verification.",
//                imageURL: nil
//            )
        ]
    }

    public static func mapAttachmentItems(from data: EmployeeIdentificationData) -> [DocumentAttachmentItem] {
        let qualificationTitle = makeTitle(
            base: "Education Certificate",
            detail: firstNonEmpty(data.highestQualificationDescription, data.empEduDoc)
        )
        let residentialTitle = makeTitle(
            base: "Residential Proof",
            detail: firstNonEmpty(data.residentialProofDescription, data.empResiDoc)
        )

        let candidates: [(title: String, fileName: String?, imageURL: String?)] = [
            (
                title: "PAN Card",
                fileName: firstNonEmpty(data.panCardName, data.panCardNo),
                imageURL: cleanOptionalValue(data.panCardUrl)
            ),
            (
                title: "Aadhaar Card",
                fileName: firstNonEmpty(data.aadharCardName, data.empIDName),
                imageURL: cleanOptionalValue(data.aadharCardUrl)
            ),
            (
                title: qualificationTitle,
                fileName: firstNonEmpty(data.highestQualificationName, data.empEduName),
                imageURL: cleanOptionalValue(data.highestQualificationUrl)
            ),
            (
                title: residentialTitle,
                fileName: firstNonEmpty(data.residentialProofName, data.empResiName),
                imageURL: cleanOptionalValue(data.residentialProofUrl)
            ),
            (
                title: "Bank Passbook",
                fileName: firstNonEmpty(data.passBookName, data.passBookDoc),
                imageURL: cleanOptionalValue(data.passBookUrl)
            ),
            (
                title: "Appointment Letter",
                fileName: firstNonEmpty(data.appointmentLetterName, data.appointLetter),
                imageURL: cleanOptionalValue(data.appointmentLetterUrl)
            )
        ]

        return candidates.compactMap { candidate in
            guard candidate.fileName != nil || candidate.imageURL != nil else {
                return nil
            }
            return DocumentAttachmentItem(
                title: candidate.title,
                proofNumber: candidate.fileName ?? Constants.emptyPlaceholder,
                imageURL: candidate.imageURL
            )
        }
    }

    public static func defaultAuthorizationItems() -> [PersonalAuthorizationItem] {
        return [
            PersonalAuthorizationItem(
                title: "Photo",
                symbolName: "person.fill",
                showsInfo: false,
                infoMessage: nil,
                imageURL: nil
            ),
            PersonalAuthorizationItem(
                title: "Signature",
                symbolName: "signature",
                showsInfo: false,
                infoMessage: nil,
                imageURL: nil
            ),
            PersonalAuthorizationItem(
                title: "L Fingerprint",
                symbolName: "touchid",
                showsInfo: true,
                infoMessage: "Left thumb fingerprint captured for employee verification.",
                imageURL: nil
            ),
            PersonalAuthorizationItem(
                title: "R Fingerprint",
                symbolName: "touchid",
                showsInfo: true,
                infoMessage: "Right thumb fingerprint captured for employee verification.",
                imageURL: nil
            )
        ]
    }

    private static func makeTitle(base: String, detail: String?) -> String {
        guard let detail = detail else { return base }
        return "\(base) - \(detail)"
    }

    private static func firstNonEmpty(_ values: String?...) -> String? {
        for value in values {
            if let cleaned = cleanOptionalValue(value) {
                return cleaned
            }
        }
        return nil
    }

    private static func cleanOptionalValue(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
