//
//  ProfileViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 02/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public enum ProfileVerificationKind: Int {
    case aadhaar = 0
    case pan = 1
    case bankDetail = 2
}

public protocol ProfileViewModelProtocol: AnyObject {
    var profile: EmployeeProfile? { get }
    var rawJobProfileData: EmployeeJobProfileData? { get }
    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }
    var onVerificationSheetReady: ((CommonRecordSheetContent) -> Void)? { get set }
    
    func loadProfile()
    func numberOfVerificationItems() -> Int
    func verificationItem(at indexPath: IndexPath) -> ProfileVerificationItem?
    func presentVerificationSheet(at index: Int, profileImage: UIImage?, fallbackImage: UIImage?)
    func numberOfDocuments() -> Int
    func document(at indexPath: IndexPath) -> ProfileDocumentItem?
}

// MARK: - Concrete Implementation

public final class ProfileViewModel: ProfileViewModelProtocol {
    
    // MARK: - Dependencies
    
    private let jobProfileService: EmployeeJobProfileServiceProtocol
    private let bankDetailsService: EmployeeBankDetailsServiceProtocol
    private let communicationService: EmployeeCommunicationServiceProtocol
    private let sessionManager: SessionManagerProtocol
    
    // MARK: - Properties
    
    public private(set) var profile: EmployeeProfile?
    public private(set) var rawJobProfileData: EmployeeJobProfileData?
    private var rawBankDetailsData: EmployeeBankDetailsData?
    private var rawCommunicationData: EmployeeCommunicationData?
    private var isFetchingProfile: Bool = false {
        didSet {
            updateLoadingState()
        }
    }

    private var isFetchingVerificationSheet: Bool = false {
        didSet {
            updateLoadingState()
        }
    }

    private static let dobInputFormatters: [DateFormatter] = {
        let formats = [
            "yyyy-MM-dd'T'HH:mm:ssXXXXX",
            "yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd",
            "dd-MM-yyyy",
            "dd/MM/yyyy",
            "MM/dd/yyyy",
            "dd MMM yyyy"
        ]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = format
            return formatter
        }
    }()

    private static let dobDisplayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd-MM-yyyy"
        return formatter
    }()
    
    private var isLoading: Bool = false {
        didSet {
            guard isLoading != oldValue else { return }
            onLoadingStateChanged?(isLoading)
        }
    }
    
    private var verificationItems: [ProfileVerificationItem] = ProfileViewModel.defaultVerificationItems() {
        didSet {
            onDataUpdated?()
        }
    }
    
    private var documents: [ProfileDocumentItem] = [] {
        didSet {
            onDataUpdated?()
        }
    }
    
    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?
    public var onVerificationSheetReady: ((CommonRecordSheetContent) -> Void)?
    
    // MARK: - Initialization
    
    public init(
        jobProfileService: EmployeeJobProfileServiceProtocol = EmployeeJobProfileService(),
        bankDetailsService: EmployeeBankDetailsServiceProtocol = EmployeeBankDetailsService(),
        communicationService: EmployeeCommunicationServiceProtocol = EmployeeCommunicationService(),
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        self.jobProfileService = jobProfileService
        self.bankDetailsService = bankDetailsService
        self.communicationService = communicationService
        self.sessionManager = sessionManager
    }
    
    // MARK: - Data Loading
    
    public func loadProfile() {
        documents = Self.defaultProfileSections()
        fetchEmployeeJobProfile()
        fetchBankDetailsStatus()
        fetchCommunicationDetails()
    }
    
    private func fetchEmployeeJobProfile() {
        guard !isFetchingProfile else { return }
        isFetchingProfile = true
        
        jobProfileService.fetchEmployeeJobProfile { [weak self] result in
            guard let self = self else { return }
            self.isFetchingProfile = false
            
            switch result {
            case .success(let response):
                self.handleJobProfileResponse(response)
                
            case .failure(let error):
                guard !error.isAuthenticationFailure else { return }
                self.onErrorOccurred?("Unable to Load Profile", error.localizedDescription)
            }
        }
    }
    
    private func handleJobProfileResponse(_ response: EmployeeJobProfileResponse) {
        guard response.isBusinessSuccess else {
            let message = response.resolvedMessage ?? AppConstants.Strings.generalError
            onErrorOccurred?("Unable to Load Profile", message)
            return
        }
        
        guard let data = response.data else { return }
        rawJobProfileData = data
        
        let display = PersonalDetailViewModel.mapToDisplayModel(data)
        let rawName = data.empName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let initials = Self.extractInitials(from: rawName.isEmpty ? display.name : rawName)
        
        let addressText = Self.resolveFormattedAddress(from: rawCommunicationData)

        profile = EmployeeProfile(
            initials: initials,
            fullName: display.name,
            employeeCode: Self.cleanField(data.empCode),
            roleTitle: Self.cleanField(data.designationName),
            probationStatus: display.jobType,
            department: "-",
            reportingManager: "-",
            dateOfJoining: "-",
            employmentType: display.jobType,
            status: display.employeeStatus,
            confirmationDate: "-",
            office: "-",
            email: display.email,
            mobile: display.mobile,
            address: addressText,
            panNumber: display.panNumber,
            aadhaarNumber: display.aadhaarNumber,
            photoURL: Self.cleanOptionalURL(data.imgUrlPhoto)
        )
        
        updateVerificationItem(
            at: 0,
            status: Self.hasValue(data.aadhaarCardNo) ? .verified : .pending
        )
        updateVerificationItem(
            at: 1,
            status: Self.hasValue(data.panNo) ? .verified : .pending
        )
        onDataUpdated?()
    }
    
    private func fetchBankDetailsStatus() {
        bankDetailsService.fetchEmployeeBankDetails { [weak self] result in
            guard let self = self else { return }
            guard case .success(let response) = result,
                  response.isBusinessSuccess,
                  let data = response.data else {
                return
            }

            self.rawBankDetailsData = data
            let isVerified = Self.hasValue(data.accountNumber) || Self.hasValue(data.bankName)
            self.updateVerificationItem(at: 2, status: isVerified ? .verified : .pending)
        }
    }

    private func fetchCommunicationDetails() {
        communicationService.fetchEmployeeCommunication { [weak self] result in
            guard let self = self else { return }
            guard case .success(let response) = result,
                  response.isBusinessSuccess,
                  let data = response.data else {
                return
            }

            self.rawCommunicationData = data
        }
    }
    
    private func updateVerificationItem(at index: Int, status: ProfileDocumentStatus) {
        guard verificationItems.indices.contains(index) else { return }
        let existing = verificationItems[index]
        guard existing.status != status else { return }
        verificationItems[index] = ProfileVerificationItem(
            title: existing.title,
            imageName: existing.imageName,
            status: status
        )
    }
    
    // MARK: - Collection Helpers
    
    public func numberOfVerificationItems() -> Int {
        return verificationItems.count
    }
    
    public func verificationItem(at indexPath: IndexPath) -> ProfileVerificationItem? {
        guard verificationItems.indices.contains(indexPath.item) else { return nil }
        return verificationItems[indexPath.item]
    }

    public func presentVerificationSheet(
        at index: Int,
        profileImage: UIImage?,
        fallbackImage: UIImage?
    ) {
        guard !isFetchingVerificationSheet,
              let kind = ProfileVerificationKind(rawValue: index) else {
            return
        }

        switch kind {
        case .aadhaar:
            loadMissingDataAndPresent(
                kind: kind,
                needsJobProfile: rawJobProfileData == nil,
                needsBankDetails: false,
                needsCommunication: rawCommunicationData == nil,
                profileImage: profileImage,
                fallbackImage: fallbackImage
            )
        case .pan:
            loadMissingDataAndPresent(
                kind: kind,
                needsJobProfile: rawJobProfileData == nil,
                needsBankDetails: false,
                needsCommunication: false,
                profileImage: profileImage,
                fallbackImage: fallbackImage
            )
        case .bankDetail:
            loadMissingDataAndPresent(
                kind: kind,
                needsJobProfile: rawJobProfileData == nil,
                needsBankDetails: rawBankDetailsData == nil,
                needsCommunication: false,
                profileImage: profileImage,
                fallbackImage: fallbackImage
            )
        }
    }

    private func loadMissingDataAndPresent(
        kind: ProfileVerificationKind,
        needsJobProfile: Bool,
        needsBankDetails: Bool,
        needsCommunication: Bool,
        profileImage: UIImage?,
        fallbackImage: UIImage?
    ) {
        var remaining = (needsJobProfile ? 1 : 0) + (needsBankDetails ? 1 : 0) + (needsCommunication ? 1 : 0)
        guard remaining > 0 else {
            presentBuiltSheet(kind: kind, profileImage: profileImage, fallbackImage: fallbackImage)
            return
        }

        isFetchingVerificationSheet = true
        var primaryError: (String, String)?

        func completeStep() {
            remaining -= 1
            guard remaining == 0 else { return }
            isFetchingVerificationSheet = false

            if let error = primaryError {
                onErrorOccurred?(error.0, error.1)
                return
            }
            presentBuiltSheet(kind: kind, profileImage: profileImage, fallbackImage: fallbackImage)
        }

        if needsJobProfile {
            jobProfileService.fetchEmployeeJobProfile { [weak self] result in
                guard let self = self else { return }
                switch result {
                case .success(let response):
                    if response.isBusinessSuccess {
                        self.handleJobProfileResponse(response)
                    } else if kind != .bankDetail {
                        primaryError = primaryError ?? (
                            "Unable to Load Details",
                            response.resolvedMessage ?? AppConstants.Strings.generalError
                        )
                    }
                case .failure(let error):
                    if !error.isAuthenticationFailure && kind != .bankDetail {
                        primaryError = primaryError ?? ("Unable to Load Details", error.localizedDescription)
                    }
                }
                completeStep()
            }
        }

        if needsBankDetails {
            bankDetailsService.fetchEmployeeBankDetails { [weak self] result in
                guard let self = self else { return }
                switch result {
                case .success(let response):
                    if response.isBusinessSuccess, let data = response.data {
                        self.rawBankDetailsData = data
                        let isVerified = Self.hasValue(data.accountNumber) || Self.hasValue(data.bankName)
                        self.updateVerificationItem(at: 2, status: isVerified ? .verified : .pending)
                    } else {
                        primaryError = primaryError ?? (
                            "Unable to Load Bank Details",
                            response.resolvedMessage ?? AppConstants.Strings.generalError
                        )
                    }
                case .failure(let error):
                    if !error.isAuthenticationFailure {
                        primaryError = primaryError ?? ("Unable to Load Bank Details", error.localizedDescription)
                    }
                }
                completeStep()
            }
        }

        if needsCommunication {
            communicationService.fetchEmployeeCommunication { [weak self] result in
                guard let self = self else { return }
                if case .success(let response) = result, response.isBusinessSuccess {
                    self.rawCommunicationData = response.data
                }
                completeStep()
            }
        }
    }

    private func presentBuiltSheet(
        kind: ProfileVerificationKind,
        profileImage: UIImage?,
        fallbackImage: UIImage?
    ) {
        let content: CommonRecordSheetContent
        switch kind {
        case .aadhaar:
            content = makeAadhaarSheetContent(profileImage: profileImage, fallbackImage: fallbackImage)
        case .pan:
            content = makePANSheetContent()
        case .bankDetail:
            content = makeBankSheetContent()
        }
        onVerificationSheetReady?(content)
    }

    private func makeAadhaarSheetContent(
        profileImage: UIImage?,
        fallbackImage: UIImage?
    ) -> CommonRecordSheetContent {
        let name = resolvedRecordName()
        let formattedDOB = Self.formatRecordDate(rawJobProfileData?.dob)
        let gender = Self.resolveGender(jobProfile: rawJobProfileData, sessionGender: sessionManager.gender)
        let summaryLines = [name, formattedDOB, gender].compactMap { Self.trimmedNonEmpty($0) }

        var fields: [CommonRecordFieldItem] = [
            CommonRecordFieldItem(
                title: "Address",
                value: Self.resolveFormattedAddress(from: rawCommunicationData)
            )
        ]

        if let aadhaar = Self.trimmedNonEmpty(rawJobProfileData?.aadhaarCardNo) {
            fields.append(CommonRecordFieldItem(title: "Aadhaar Number", value: aadhaar))
        }

        let header = CommonRecordProfileHeader(
            image: profileImage,
            imageURL: Self.cleanOptionalURL(rawJobProfileData?.imgUrlPhoto),
            fallbackImage: fallbackImage,
            lines: summaryLines.isEmpty ? ["-"] : summaryLines
        )

        return CommonRecordSheetContent(
            title: "Aadhaar details as per record",
            profileHeader: header,
            fields: fields
        )
    }

    private func makePANSheetContent() -> CommonRecordSheetContent {
        let fields: [CommonRecordFieldItem] = [
            CommonRecordFieldItem(title: "Name as per record", value: resolvedRecordName()),
            CommonRecordFieldItem(title: "PAN Number", value: Self.cleanField(rawJobProfileData?.panNo)),
            CommonRecordFieldItem(
                title: "Date of Birth",
                value: Self.formatRecordDate(rawJobProfileData?.dob) ?? "-"
            ),
            CommonRecordFieldItem(title: "Father's Name", value: Self.cleanField(rawJobProfileData?.fatherName))
        ]

        return CommonRecordSheetContent(
            title: "PAN details as per record",
            fields: fields
        )
    }

    private func makeBankSheetContent() -> CommonRecordSheetContent {
        let recordName = resolvedRecordName()
        let hasBankRecord = Self.hasValue(rawBankDetailsData?.accountNumber)
            || Self.hasValue(rawBankDetailsData?.bankName)
            || Self.hasValue(rawBankDetailsData?.ifscCode)

        let nameAsPerBank = Self.trimmedNonEmpty(rawBankDetailsData?.accountHolderName)
            ?? (hasBankRecord && recordName != "-" ? recordName : "-")

        var fields: [CommonRecordFieldItem] = [
            CommonRecordFieldItem(title: "Name as per record", value: recordName),
            CommonRecordFieldItem(title: "Name as per Bank", value: nameAsPerBank)
        ]

        if let bankName = Self.trimmedNonEmpty(rawBankDetailsData?.bankName) {
            fields.append(CommonRecordFieldItem(title: "Bank Name", value: bankName))
        }

        fields.append(
            CommonRecordFieldItem(
                title: "Account Number",
                value: Self.cleanField(rawBankDetailsData?.accountNumber)
            )
        )
        fields.append(
            CommonRecordFieldItem(
                title: "IFS Code",
                value: Self.cleanField(rawBankDetailsData?.ifscCode)
            )
        )

        return CommonRecordSheetContent(
            title: "Bank details as per record",
            fields: fields
        )
    }

    private func resolvedRecordName() -> String {
        if let empName = Self.trimmedNonEmpty(rawJobProfileData?.empName) {
            return empName
        }
        if let sessionName = Self.trimmedNonEmpty(sessionManager.employeeName) {
            return sessionName
        }
        return "-"
    }
    
    // MARK: - Table Helpers
    
    public func numberOfDocuments() -> Int {
        return documents.count
    }
    
    public func document(at indexPath: IndexPath) -> ProfileDocumentItem? {
        guard indexPath.row < documents.count else { return nil }
        return documents[indexPath.row]
    }
    
    // MARK: - Private Helpers
    
    private func updateLoadingState() {
        isLoading = isFetchingProfile || isFetchingVerificationSheet
    }

    private static func hasValue(_ value: String?) -> Bool {
        let cleaned = cleanField(value)
        return cleaned != "-"
    }
    
    private static func defaultVerificationItems() -> [ProfileVerificationItem] {
        return [
            ProfileVerificationItem(title: "Aadhaar", imageName: "aadhaar_icon", status: .pending),
            ProfileVerificationItem(title: "PAN", imageName: "pan_icon", status: .pending),
            ProfileVerificationItem(title: "Bank Detail", imageName: "bank_icon", status: .pending)
        ]
    }
    
    private static func cleanField(_ value: String?) -> String {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return "-"
        }
        return trimmed
    }

    private static func trimmedNonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty,
              trimmed.lowercased() != "null" else {
            return nil
        }
        return trimmed
    }

    private static func formatRecordDate(_ rawValue: String?) -> String? {
        guard let trimmed = trimmedNonEmpty(rawValue) else {
            return nil
        }
        let normalized = trimmed.replacingOccurrences(
            of: #"\.[0-9]+$"#,
            with: "",
            options: .regularExpression
        )
        for formatter in dobInputFormatters {
            if let date = formatter.date(from: normalized) {
                return dobDisplayFormatter.string(from: date)
            }
        }
        return trimmed
    }

    private static func resolveGender(
        jobProfile: EmployeeJobProfileData?,
        sessionGender: String?
    ) -> String? {
        if let gender = trimmedNonEmpty(jobProfile?.gender) {
            return gender
        }
        if let sessionGender = trimmedNonEmpty(sessionGender) {
            return sessionGender
        }
        guard let salutation = trimmedNonEmpty(jobProfile?.salutation)?.lowercased() else {
            return nil
        }
        let cleaned = salutation.replacingOccurrences(of: ".", with: "")
        switch cleaned {
        case "mr", "shri", "master":
            return "Male"
        case "mrs", "ms", "miss", "smt", "kumari":
            return "Female"
        default:
            return nil
        }
    }

    private static func resolveFormattedAddress(from data: EmployeeCommunicationData?) -> String {
        guard let data = data else { return "-" }

        let permanent = formatAddressParts(
            [data.village, data.po, data.ps, data.tehsil, data.dist, data.state],
            pin: data.pin
        )
        if let permanent = permanent {
            return permanent
        }

        let present = formatAddressParts(
            [data.doorNo1, data.streetName1, data.areaName1, data.tehsil1, data.district1, data.state1],
            pin: data.pin1
        )
        return present ?? "-"
    }

    private static func formatAddressParts(_ rawParts: [String?], pin: String?) -> String? {
        let parts = rawParts.compactMap { trimmedNonEmpty($0) }
        let cleanedPin = trimmedNonEmpty(pin)
        guard !parts.isEmpty || cleanedPin != nil else { return nil }

        let body = parts.joined(separator: ", ")
        if let cleanedPin = cleanedPin {
            return body.isEmpty ? cleanedPin : "\(body) - \(cleanedPin)"
        }
        return body
    }

    private static func cleanOptionalURL(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty,
              trimmed.lowercased() != "null" else {
            return nil
        }
        return trimmed
    }
    
    private static func extractInitials(from name: String) -> String {
        let words = name
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        let initials = words.prefix(2).compactMap { $0.first.map { String($0).uppercased() } }.joined()
        return initials.isEmpty ? "?" : initials
    }
    
    private static func defaultProfileSections() -> [ProfileDocumentItem] {
        return [
            ProfileDocumentItem(
                id: "1",
                title: "Personal Details",
                subtitle: "Employee Personal Information",
                image: "personal_details"
            ),
            ProfileDocumentItem(
                id: "2",
                title: "Professional Details",
                subtitle: "Professional Detail Information",
                image: "professional_details"
            ),
            ProfileDocumentItem(
                id: "3",
                title: "Attachment Details",
                subtitle: "Attachment Detail Information",
                image: "employee_documents"
            ),
            ProfileDocumentItem(
                id: "4",
                title: "Bank Details",
                subtitle: "Employee Bank Account Information",
                image: "bank_details"
            ),
            ProfileDocumentItem(
                id: "5",
                title: "Family Details",
                subtitle: "Employee Family Information",
                image: "family_details"
            ),
            ProfileDocumentItem(
                id: "6",
                title: "Communication Details",
                subtitle: "Employee Contact and Address Information",
                image: "communication_details"
            ),
            ProfileDocumentItem(
                id: "7",
                title: "Physical Details",
                subtitle: "Employee Physical Information",
                image: "physical_details"
            )
        ]
    }
}
