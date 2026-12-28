//
//  NumberVerificationCoordinator.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

// MARK: - Base Coordinator Protocol

public protocol Coordinator: AnyObject {
    var navigationController: UINavigationController { get set }
    func start()
}

// MARK: - Number Verification Coordinator Protocol

public protocol NumberVerificationCoordinatorProtocol: Coordinator {
    func showOTPVerification(countryCode: String, phoneNumber: String, verificationId: String?)
    func didFinishVerification(response: VerifyOTPResponse)
    func navigateBack()
    func popToRoot()
}

// MARK: - Delegate Protocol

public protocol NumberVerificationCoordinatorDelegate: AnyObject {
    func numberVerificationCoordinator(
        _ coordinator: NumberVerificationCoordinator,
        didCompleteVerificationWith response: VerifyOTPResponse
    )
}

// MARK: - Concrete Coordinator Implementation

public final class NumberVerificationCoordinator: NumberVerificationCoordinatorProtocol {
    
    // MARK: - Properties
    
    public var navigationController: UINavigationController
    public var childCoordinators: [Coordinator] = []
    
    private let verificationService: NumberVerificationServiceProtocol
    
    public weak var delegate: NumberVerificationCoordinatorDelegate?
    public var onVerificationCompleted: ((VerifyOTPResponse) -> Void)?
    
    // MARK: - Initializer
    
    public init(
        navigationController: UINavigationController,
        verificationService: NumberVerificationServiceProtocol = NumberVerificationService()
    ) {
        self.navigationController = navigationController
        self.verificationService = verificationService
    }
    
    // MARK: - Start Flow
    
    public func start() {
        let viewModel = NumberVerificationViewModel(
            verificationService: verificationService,
            coordinator: self
        )
        let viewController = NumberVerificationViewController(viewModel: viewModel)
        navigationController.pushViewController(viewController, animated: true)
    }
    
    // MARK: - Navigation Actions
    
    public func showOTPVerification(
        countryCode: String,
        phoneNumber: String,
        verificationId: String?
    ) {
        let viewModel = OTPVerificationViewModel(
            countryCode: countryCode,
            phoneNumber: phoneNumber,
            verificationId: verificationId,
            verificationService: verificationService,
            coordinator: self
        )
        let viewController = OTPVerificationViewController(viewModel: viewModel)
        navigationController.pushViewController(viewController, animated: true)
    }
    
    public func didFinishVerification(response: VerifyOTPResponse) {
        // Trigger completion callback and delegate
        onVerificationCompleted?(response)
        delegate?.numberVerificationCoordinator(self, didCompleteVerificationWith: response)
        
        // Present Success Feedback Alert or proceed to next destination
        let alert = UIAlertController(
            title: "Verified!",
            message: response.message.isEmpty ? "Your phone number has been successfully verified." : response.message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Continue", style: .default) { [weak self] _ in
            self?.navigationController.popToRootViewController(animated: true)
        })
        navigationController.present(alert, animated: true)
    }
    
    public func navigateBack() {
        navigationController.popViewController(animated: true)
    }
    
    public func popToRoot() {
        navigationController.popToRootViewController(animated: true)
    }
}
