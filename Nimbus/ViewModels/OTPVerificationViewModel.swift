//
//  OTPVerificationViewModel.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

// MARK: - Protocol Definition

public protocol OTPVerificationViewModelProtocol: AnyObject {
    var countryCode: String { get }
    var phoneNumber: String { get }
    var formattedMaskedNumber: String { get }
    var otpLength: Int { get }
    var otpDigits: [String] { get }
    var isOTPComplete: Bool { get }
    var isResendEnabled: Bool { get }
    var timerDisplayString: String { get }
    
    // Bindings
    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onErrorOccurred: ((String) -> Void)? { get set }
    var onTimerTick: ((String, Bool) -> Void)? { get set }
    var onOTPCompletionStateChanged: ((Bool) -> Void)? { get set }
    var onVerificationSuccess: ((VerifyOTPResponse) -> Void)? { get set }
    var onClearDigits: (() -> Void)? { get set }
    
    // Actions
    func updateDigit(_ digit: String, at index: Int)
    func autofillOTP(_ fullOTP: String)
    func verifyOTP()
    func resendOTP()
    func changePhoneNumber()
    func startCountdown()
    func stopCountdown()
}

// MARK: - Concrete Implementation

public final class OTPVerificationViewModel: OTPVerificationViewModelProtocol {
    
    // MARK: - Dependencies
    
    private let verificationService: NumberVerificationServiceProtocol
    public weak var coordinator: NumberVerificationCoordinatorProtocol?
    
    // MARK: - State Properties
    
    public let countryCode: String
    public let phoneNumber: String
    public private(set) var verificationId: String?
    public let otpLength: Int = AppConstants.Verification.otpLength
    
    public private(set) var otpDigits: [String]
    
    public var fullOTP: String {
        return otpDigits.joined()
    }
    
    public var isOTPComplete: Bool {
        return fullOTP.count == otpLength
    }
    
    public var formattedMaskedNumber: String {
        let full = "\(countryCode) \(phoneNumber)"
        return full.maskedPhoneNumber()
    }
    
    // MARK: - Resend Timer
    
    private var countdownTimer: Timer?
    private var secondsRemaining: Int = AppConstants.Verification.resendCooldownSeconds
    
    public var isResendEnabled: Bool {
        return secondsRemaining <= 0
    }
    
    public var timerDisplayString: String {
        if secondsRemaining > 0 {
            let minutes = secondsRemaining / 60
            let seconds = secondsRemaining % 60
            return String(format: "%02d:%02d", minutes, seconds)
        }
        return ""
    }
    
    // MARK: - Bindings
    
    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onErrorOccurred: ((String) -> Void)?
    public var onTimerTick: ((String, Bool) -> Void)?
    public var onOTPCompletionStateChanged: ((Bool) -> Void)?
    public var onVerificationSuccess: ((VerifyOTPResponse) -> Void)?
    public var onClearDigits: (() -> Void)?
    
    // MARK: - Initialization
    
    public init(
        countryCode: String,
        phoneNumber: String,
        verificationId: String? = nil,
        verificationService: NumberVerificationServiceProtocol = NumberVerificationService(),
        coordinator: NumberVerificationCoordinatorProtocol? = nil
    ) {
        self.countryCode = countryCode
        self.phoneNumber = phoneNumber
        self.verificationId = verificationId
        self.verificationService = verificationService
        self.coordinator = coordinator
        self.otpDigits = Array(repeating: "", count: AppConstants.Verification.otpLength)
    }
    
    deinit {
        stopCountdown()
    }
    
    // MARK: - Digit Input Handlers
    
    public func updateDigit(_ digit: String, at index: Int) {
        guard index >= 0 && index < otpLength else { return }
        otpDigits[index] = digit
        onOTPCompletionStateChanged?(isOTPComplete)
    }
    
    public func autofillOTP(_ fullOTP: String) {
        let clean = fullOTP.digitsOnly
        guard clean.count == otpLength else { return }
        for (i, char) in clean.enumerated() {
            otpDigits[i] = String(char)
        }
        onOTPCompletionStateChanged?(true)
    }
    
    // MARK: - Verification
    
    public func verifyOTP() {
        guard isOTPComplete else {
            onErrorOccurred?(AppConstants.Strings.incompleteOTPError)
            return
        }
        
        onLoadingStateChanged?(true)
        
        verificationService.verifyOTP(
            countryCode: countryCode,
            phoneNumber: phoneNumber,
            otp: fullOTP,
            verificationId: verificationId
        ) { [weak self] result in
            guard let self = self else { return }
            self.onLoadingStateChanged?(false)
            
            switch result {
            case .success(let response):
                self.stopCountdown()
                self.onVerificationSuccess?(response)
                self.coordinator?.didFinishVerification(response: response)
                
            case .failure(let error):
                self.onErrorOccurred?(error.localizedDescription)
                self.onClearDigits?()
                self.otpDigits = Array(repeating: "", count: self.otpLength)
                self.onOTPCompletionStateChanged?(false)
            }
        }
    }
    
    // MARK: - Resend Logic
    
    public func resendOTP() {
        guard isResendEnabled else { return }
        
        onLoadingStateChanged?(true)
        
        verificationService.resendOTP(
            countryCode: countryCode,
            phoneNumber: phoneNumber,
            verificationId: verificationId
        ) { [weak self] result in
            guard let self = self else { return }
            self.onLoadingStateChanged?(false)
            
            switch result {
            case .success(let response):
                self.verificationId = response.verificationId
                self.otpDigits = Array(repeating: "", count: self.otpLength)
                self.onClearDigits?()
                self.onOTPCompletionStateChanged?(false)
                self.startCountdown()
            case .failure(let error):
                self.onErrorOccurred?(error.localizedDescription)
            }
        }
    }
    
    public func changePhoneNumber() {
        stopCountdown()
        coordinator?.navigateBack()
    }
    
    // MARK: - Countdown Timer
    
    public func startCountdown() {
        stopCountdown()
        secondsRemaining = AppConstants.Verification.resendCooldownSeconds
        onTimerTick?(timerDisplayString, isResendEnabled)
        
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.secondsRemaining -= 1
            
            if self.secondsRemaining <= 0 {
                self.stopCountdown()
                self.onTimerTick?("", true)
            } else {
                self.onTimerTick?(self.timerDisplayString, false)
            }
        }
    }
    
    public func stopCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = nil
    }
}
