//
//  NumberVerificationViewModel.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol NumberVerificationViewModelProtocol: AnyObject {
    var selectedCountry: CountryCode { get }
    var phoneNumber: String { get }
    var formattedFullNumber: String { get }
    var isValidPhoneNumber: Bool { get }
    var availableCountries: [CountryCode] { get }
    
    // Bindings
    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onErrorOccurred: ((String) -> Void)? { get set }
    var onValidationStateChanged: ((Bool) -> Void)? { get set }
    var onOTPSentSuccessfully: ((SendOTPResponse) -> Void)? { get set }
    
    // Actions
    func updatePhoneNumber(_ text: String)
    func selectCountry(_ country: CountryCode)
    func sendOTP()
}

// MARK: - Concrete Implementation

public final class NumberVerificationViewModel: NumberVerificationViewModelProtocol {
    
    // MARK: - Dependencies
    
    private let verificationService: NumberVerificationServiceProtocol
    public weak var coordinator: NumberVerificationCoordinatorProtocol?
    
    // MARK: - Properties
    
    public private(set) var selectedCountry: CountryCode = CountryCode.default {
        didSet {
            validateCurrentInput()
        }
    }
    
    public private(set) var phoneNumber: String = "" {
        didSet {
            validateCurrentInput()
        }
    }
    
    public var formattedFullNumber: String {
        return "\(selectedCountry.dialCode) \(phoneNumber)"
    }
    
    public private(set) var isValidPhoneNumber: Bool = false {
        didSet {
            onValidationStateChanged?(isValidPhoneNumber)
        }
    }
    
    public var availableCountries: [CountryCode] {
        return CountryCode.supportedCountries
    }
    
    // MARK: - Bindings
    
    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onErrorOccurred: ((String) -> Void)?
    public var onValidationStateChanged: ((Bool) -> Void)?
    public var onOTPSentSuccessfully: ((SendOTPResponse) -> Void)?
    
    // MARK: - Initialization
    
    public init(
        verificationService: NumberVerificationServiceProtocol = NumberVerificationService(),
        coordinator: NumberVerificationCoordinatorProtocol? = nil
    ) {
        self.verificationService = verificationService
        self.coordinator = coordinator
    }
    
    // MARK: - User Intent Actions
    
    public func updatePhoneNumber(_ text: String) {
        // Strip non-digits and cap max length
        let digits = text.digitsOnly
        if digits.count <= AppConstants.Verification.maxPhoneNumberLength {
            self.phoneNumber = digits
        }
    }
    
    public func selectCountry(_ country: CountryCode) {
        self.selectedCountry = country
    }
    
    private func validateCurrentInput() {
        let valid = PhoneNumberValidator.isValid(
            countryCode: selectedCountry.dialCode,
            phoneNumber: phoneNumber
        )
        if valid != self.isValidPhoneNumber {
            self.isValidPhoneNumber = valid
        }
    }
    
    public func sendOTP() {
        guard isValidPhoneNumber else {
            onErrorOccurred?(AppConstants.Strings.invalidPhoneError)
            return
        }
        
        onLoadingStateChanged?(true)
        
        verificationService.sendOTP(
            countryCode: selectedCountry.dialCode,
            phoneNumber: phoneNumber
        ) { [weak self] result in
            guard let self = self else { return }
            self.onLoadingStateChanged?(false)
            
            switch result {
            case .success(let response):
                self.onOTPSentSuccessfully?(response)
                self.coordinator?.showOTPVerification(
                    countryCode: self.selectedCountry.dialCode,
                    phoneNumber: self.phoneNumber,
                    verificationId: response.verificationId
                )
            case .failure(let error):
                self.onErrorOccurred?(error.localizedDescription)
            }
        }
    }
}
