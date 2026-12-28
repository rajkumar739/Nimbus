//
//  RegistrationViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import UIKit

public protocol RegistrationViewModelProtocol: AnyObject {
    var employeeCode: String { get }
    var employeeName: String { get }
    var isFaceReadyForCapture: Bool { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }

    var onLoadingChanged: ((Bool) -> Void)? { get set }
    var onFaceStatusChanged: ((String, UIColor, Bool) -> Void)? { get set }
    var onRegistrationSuccess: ((String) -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }
    var onReadyForLiveFaceVerification: ((String) -> Void)? { get set }
    var onFaceVerificationSuccess: ((String) -> Void)? { get set }
    var onVerificationError: ((_ title: String, _ message: String, _ canRetry: Bool, _ requiresReauthentication: Bool) -> Void)? { get set }

    func updateQuality(_ assessment: FaceQualityAssessment)
    func validateBeforeCapture() -> Bool
    func submitCapturedFace(_ result: FaceRegistrationResult)
    func handleFaceError(_ error: FaceError)
    func resetFaceState()

    func prepareFaceVerification()
    func handleLiveFaceVerificationResult(_ result: FaceVerificationResult)
    func handleVerificationFaceError(_ error: FaceError)
}

public final class RegistrationViewModel: RegistrationViewModelProtocol {

    // MARK: - Dependencies

    private let faceRegistrationAPIService: FaceRegistrationAPIServiceProtocol
    private let companySelectionService: CompanySelectionServiceProtocol
    private let faceStorage: FaceStorageProtocol
    private let faceEmbeddingManager: FaceEmbeddingManagerProtocol
    private let faceVerifier: FaceVerifierProtocol
    private let faceConfiguration: FaceConfiguration
    private let sessionManager: SessionManagerProtocol

    // MARK: - Public State

    public var employeeCode: String {
        sessionManager.empCode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    public var employeeName: String {
        let name = sessionManager.employeeName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Employee" : name
    }

    public private(set) var isFaceReadyForCapture: Bool = false
    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingChanged?(isLoading)
        }
    }

    public private(set) var loadingMessage: String = AppConstants.Face.RegisterFace.registeringFace

    // MARK: - Bindings

    public var onLoadingChanged: ((Bool) -> Void)?
    public var onFaceStatusChanged: ((String, UIColor, Bool) -> Void)?
    public var onRegistrationSuccess: ((String) -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?
    public var onReadyForLiveFaceVerification: ((String) -> Void)?
    public var onFaceVerificationSuccess: ((String) -> Void)?
    public var onVerificationError: ((_ title: String, _ message: String, _ canRetry: Bool, _ requiresReauthentication: Bool) -> Void)?

    // MARK: - Private State

    private var lastGuidanceMessage: String = AppConstants.Face.RegisterFace.initialFacePrompt
    private var isServerFaceIDMatched: Bool = false

    // MARK: - Initialization

    public init(
        faceRegistrationAPIService: FaceRegistrationAPIServiceProtocol = FaceRegistrationAPIService(),
        companySelectionService: CompanySelectionServiceProtocol = CompanySelectionService(),
        faceStorage: FaceStorageProtocol = FaceStorageService(),
        faceEmbeddingManager: FaceEmbeddingManagerProtocol = FaceEmbeddingManager(),
        faceVerifier: FaceVerifierProtocol = FaceVerifier(),
        faceConfiguration: FaceConfiguration = .default,
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        self.faceRegistrationAPIService = faceRegistrationAPIService
        self.companySelectionService = companySelectionService
        self.faceStorage = faceStorage
        self.faceEmbeddingManager = faceEmbeddingManager
        self.faceVerifier = faceVerifier
        self.faceConfiguration = faceConfiguration
        self.sessionManager = sessionManager
    }

    // MARK: - Face Validation & State

    public func updateQuality(_ assessment: FaceQualityAssessment) {
        isFaceReadyForCapture = assessment.isValid
        let message = assessment.status.userGuidanceMessage
        lastGuidanceMessage = message
        onFaceStatusChanged?(message, assessment.status.feedbackColor, isFaceReadyForCapture)
    }

    public func resetFaceState() {
        isFaceReadyForCapture = false
        lastGuidanceMessage = AppConstants.Face.RegisterFace.initialFacePrompt
        onFaceStatusChanged?(lastGuidanceMessage, AppColors.textSecondary, false)
    }

    public func validateBeforeCapture() -> Bool {
        guard !isLoading else { return false }

        guard !employeeCode.isEmpty else {
            onErrorOccurred?("Registration Failed", AppConstants.Strings.companySelectionMissingEmpCode)
            return false
        }

        guard isFaceReadyForCapture else {
            let message = lastGuidanceMessage.isEmpty
                ? AppConstants.Face.RegisterFace.capturePromptMessage
                : lastGuidanceMessage
            onErrorOccurred?(AppConstants.Face.RegisterFace.capturePromptTitle, message)
            return false
        }

        return true
    }

    // MARK: - API Submission

    public func submitCapturedFace(_ result: FaceRegistrationResult) {
        guard !isLoading else { return }

        guard !employeeCode.isEmpty else {
            onErrorOccurred?("Registration Failed", AppConstants.Strings.companySelectionMissingEmpCode)
            return
        }

        guard let token = sessionManager.authToken?.trimmingCharacters(in: .whitespacesAndNewlines),
              !token.isEmpty,
              !sessionManager.isTokenExpired else {
            sessionManager.handleUnauthorizedSession(reason: AppConstants.Strings.sessionExpiredMessage)
            return
        }

        guard let empFaceBase64 = result.registeredFace.thumbnailBase64?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !empFaceBase64.isEmpty else {
            onErrorOccurred?(
                "Capture Failed",
                "Unable to convert the captured face image to Base64. Please try again."
            )
            return
        }

        let request = FaceRegistrationRequest(
            empCode: employeeCode,
            type: "FACE",
            empFaceID: empFaceBase64
        )

        loadingMessage = AppConstants.Face.RegisterFace.registeringFace
        isLoading = true
        faceRegistrationAPIService.registerFace(request: request, token: token) { [weak self] apiResult in
            guard let self = self else { return }
            self.isLoading = false

            switch apiResult {
            case .success(let response):
                if response.isBusinessSuccess {
                    self.sessionManager.updateFaceID(empFaceBase64)
                    let successMessage = response.resolvedMessage
                        ?? AppConstants.Face.RegisterFace.faceRegisteredSuccess
                    self.onRegistrationSuccess?(successMessage)
                } else {
                    let errorMessage = response.resolvedMessage ?? AppConstants.Strings.generalError
                    self.onErrorOccurred?("Registration Failed", errorMessage)
                }

            case .failure(let error):
                guard !error.isAuthenticationFailure else { return }
                self.onErrorOccurred?("Registration Failed", error.localizedDescription)
            }
        }
    }

    public func handleFaceError(_ error: FaceError) {
        isFaceReadyForCapture = false
        onErrorOccurred?(AppConstants.Face.RegisterFace.capturePromptTitle, error.localizedDescription)
    }

    // MARK: - AttendanceMark Face Verification & Check-In Flow

    public func prepareFaceVerification() {
        guard !isLoading else { return }
        isServerFaceIDMatched = false

        guard !employeeCode.isEmpty else {
            onVerificationError?("Verification Failed", AppConstants.Strings.companySelectionMissingEmpCode, false, false)
            return
        }

        guard let compID = sessionManager.compID else {
            onVerificationError?("Verification Failed", AppConstants.Strings.companySelectionMissingCompanyID, false, false)
            return
        }

        guard let token = sessionManager.authToken?.trimmingCharacters(in: .whitespacesAndNewlines),
              !token.isEmpty,
              !sessionManager.isTokenExpired else {
            sessionManager.handleUnauthorizedSession(reason: AppConstants.Strings.sessionExpiredMessage)
            onVerificationError?(AppConstants.Strings.sessionExpiredTitle, AppConstants.Strings.sessionExpiredMessage, false, true)
            return
        }

        loadingMessage = "Verifying Face ID..."
        isLoading = true
        let request = CompanyDatabaseRequest(compID: compID, empCode: employeeCode)

        companySelectionService.selectCompany(request: request) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .failure(let error):
                self.isLoading = false
                if error.isAuthenticationFailure {
                    self.sessionManager.clearSession()
                    self.onVerificationError?(AppConstants.Strings.sessionExpiredTitle, error.localizedDescription, false, true)
                } else {
                    self.onVerificationError?("Verification Failed", error.localizedDescription, true, false)
                }

            case .success(let response):
                guard response.isBusinessSuccess else {
                    self.isLoading = false
                    let message = response.resolvedMessage ?? AppConstants.Strings.generalError
                    self.onVerificationError?("Verification Failed", message, true, false)
                    return
                }

                guard let apiFaceID = response.resolvedFaceID else {
                    self.isLoading = false
                    self.onVerificationError?(
                        AppConstants.Face.Verification.faceNotRegisteredTitle,
                        "No registered Face ID was returned by the server. Please register your face first.",
                        false,
                        false
                    )
                    return
                }

                self.sessionManager.updateFaceID(apiFaceID)
                self.compareAPIFaceIDWithLocalFace(apiFaceID)
            }
        }
    }

    public func handleLiveFaceVerificationResult(_ result: FaceVerificationResult) {
        guard isServerFaceIDMatched else {
            onVerificationError?(
                "Face Verification Failed",
                "Server Face ID verification has not completed. Please try again.",
                true,
                false
            )
            return
        }

        guard result.isMatch else {
            onVerificationError?(
                "Face Mismatch",
                AppConstants.Face.Verification.verificationFailed(percentage: result.similarityPercentageString),
                true,
                false
            )
            return
        }

        let verifiedMessage = "Face verified successfully"
        onFaceStatusChanged?(verifiedMessage, AppColors.feedbackSuccess, true)
        onFaceVerificationSuccess?(verifiedMessage)
    }

    public func handleVerificationFaceError(_ error: FaceError) {
        let canRetry: Bool
        switch error {
        case .faceNotRegistered:
            canRetry = false
        default:
            canRetry = true
        }
        onVerificationError?("Face Verification Failed", error.localizedDescription, canRetry, false)
    }

    // MARK: - Private FaceID Comparison

    private func compareAPIFaceIDWithLocalFace(_ apiFaceID: String) {
        let cleanedAPI = normalizeBase64Payload(apiFaceID)
        let localFace = faceStorage.getFace(for: employeeCode)

        if let localFace = localFace {
            let localRecognitionID = localFace.metadata["faceRecognitionId"].map(normalizeBase64Payload)
            let localThumbnail = localFace.thumbnailBase64.map(normalizeBase64Payload)

            if cleanedAPI == localRecognitionID || cleanedAPI == localThumbnail {
                finishAPIFaceIDMatch(with: localFace)
                return
            }

            if let apiEmbedding = [Float].fromBase64Embedding(cleanedAPI) {
                let similarity = faceVerifier.computeSimilarity(apiEmbedding, localFace.embedding)
                if similarity >= faceConfiguration.verificationSimilarityThreshold {
                    finishAPIFaceIDMatch(with: localFace)
                } else {
                    failAPIFaceIDMismatch()
                }
                return
            }

            if let imageData = Data(base64Encoded: cleanedAPI),
               let image = UIImage(data: imageData) {
                faceEmbeddingManager.extractEmbedding(from: image) { [weak self] embeddingResult in
                    DispatchQueue.main.async {
                        guard let self = self else { return }
                        switch embeddingResult {
                        case .success(let apiEmbedding):
                            let similarity = self.faceVerifier.computeSimilarity(apiEmbedding, localFace.embedding)
                            if similarity >= self.faceConfiguration.verificationSimilarityThreshold {
                                self.finishAPIFaceIDMatch(with: localFace)
                            } else {
                                self.failAPIFaceIDMismatch()
                            }
                        case .failure:
                            self.failAPIFaceIDMismatch()
                        }
                    }
                }
                return
            }

            failAPIFaceIDMismatch()
            return
        }

        // No local profile stored yet: materialize from server biometric payload so live camera can verify against it.
        if let apiEmbedding = [Float].fromBase64Embedding(cleanedAPI) {
            let syncedFace = RegisteredFace(
                userId: employeeCode,
                userName: employeeName,
                embedding: apiEmbedding,
                thumbnailBase64: nil,
                metadata: ["faceRecognitionId": cleanedAPI]
            )
            saveSyncedFaceAndProceed(syncedFace)
            return
        }

        if let imageData = Data(base64Encoded: cleanedAPI),
           let image = UIImage(data: imageData) {
            faceEmbeddingManager.extractEmbedding(from: image) { [weak self] embeddingResult in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    switch embeddingResult {
                    case .success(let apiEmbedding):
                        let syncedFace = RegisteredFace(
                            userId: self.employeeCode,
                            userName: self.employeeName,
                            embedding: apiEmbedding,
                            thumbnailBase64: cleanedAPI,
                            metadata: ["faceRecognitionId": apiEmbedding.toBase64Embedding()]
                        )
                        self.saveSyncedFaceAndProceed(syncedFace)
                    case .failure:
                        self.isLoading = false
                        self.onVerificationError?(
                            AppConstants.Face.Verification.faceNotRegisteredTitle,
                            AppConstants.Face.Verification.faceNotRegisteredMessage,
                            false,
                            false
                        )
                    }
                }
            }
            return
        }

        isLoading = false
        onVerificationError?(
            AppConstants.Face.Verification.faceNotRegisteredTitle,
            AppConstants.Face.Verification.faceNotRegisteredMessage,
            false,
            false
        )
    }

    private func saveSyncedFaceAndProceed(_ face: RegisteredFace) {
        do {
            try faceStorage.saveFace(face)
            finishAPIFaceIDMatch(with: face)
        } catch {
            isLoading = false
            onVerificationError?("Verification Failed", error.localizedDescription, false, false)
        }
    }

    private func finishAPIFaceIDMatch(with _: RegisteredFace) {
        isLoading = false
        isServerFaceIDMatched = true
        onReadyForLiveFaceVerification?(employeeCode)
    }

    private func failAPIFaceIDMismatch() {
        isLoading = false
        isServerFaceIDMatched = false
        onVerificationError?(
            "Face Mismatch",
            "Your registered Face ID does not match the server Face ID. Please re-register your face or contact your administrator.",
            false,
            false
        )
    }

    private func normalizeBase64Payload(_ value: String) -> String {
        var trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if let commaIndex = trimmed.firstIndex(of: ","),
           trimmed[..<commaIndex].lowercased().contains("base64") {
            trimmed = String(trimmed[trimmed.index(after: commaIndex)...])
        }
        return trimmed.replacingOccurrences(of: "\\s+", with: "", options: .regularExpression)
    }
}
