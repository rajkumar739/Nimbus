//
//  EmployeeIdentificationService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import Foundation

/// Protocol abstraction for fetching the authenticated employee's identification documents.
public protocol EmployeeIdentificationServiceProtocol: AnyObject {
    func fetchEmployeeIdentification(
        completion: @escaping (Result<EmployeeIdentificationResponse, NetworkError>) -> Void
    )
    func fetchEmployeeIdentification() async throws -> EmployeeIdentificationResponse
}

/// Concrete service calling `GET /GetEmployeeIdentification` with Bearer authorization.
public final class EmployeeIdentificationService: EmployeeIdentificationServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchEmployeeIdentification(
        completion: @escaping (Result<EmployeeIdentificationResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getEmployeeIdentification,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func fetchEmployeeIdentification() async throws -> EmployeeIdentificationResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchEmployeeIdentification { result in
                continuation.resume(with: result)
            }
        }
    }
}
