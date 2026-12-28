//
//  EmployeeCommunicationService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

/// Protocol abstraction for fetching the authenticated employee's communication/address details.
public protocol EmployeeCommunicationServiceProtocol: AnyObject {
    func fetchEmployeeCommunication(
        completion: @escaping (Result<EmployeeCommunicationResponse, NetworkError>) -> Void
    )
    func fetchEmployeeCommunication() async throws -> EmployeeCommunicationResponse
}

/// Concrete service calling `GET /GetEmployeeCommunication` with Bearer authorization.
public final class EmployeeCommunicationService: EmployeeCommunicationServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchEmployeeCommunication(
        completion: @escaping (Result<EmployeeCommunicationResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getEmployeeCommunication,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func fetchEmployeeCommunication() async throws -> EmployeeCommunicationResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchEmployeeCommunication { result in
                continuation.resume(with: result)
            }
        }
    }
}
