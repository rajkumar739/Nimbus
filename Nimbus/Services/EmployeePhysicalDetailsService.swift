//
//  EmployeePhysicalDetailsService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

/// Protocol abstraction for fetching the authenticated employee's physical details.
public protocol EmployeePhysicalDetailsServiceProtocol: AnyObject {
    func fetchEmployeePhysicalDetails(
        completion: @escaping (Result<EmployeePhysicalDetailsResponse, NetworkError>) -> Void
    )
    func fetchEmployeePhysicalDetails() async throws -> EmployeePhysicalDetailsResponse
}

/// Concrete service calling `GET /GetEmployeePhysicalDetails` with Bearer authorization.
public final class EmployeePhysicalDetailsService: EmployeePhysicalDetailsServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchEmployeePhysicalDetails(
        completion: @escaping (Result<EmployeePhysicalDetailsResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getEmployeePhysicalDetails,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func fetchEmployeePhysicalDetails() async throws -> EmployeePhysicalDetailsResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchEmployeePhysicalDetails { result in
                continuation.resume(with: result)
            }
        }
    }
}
