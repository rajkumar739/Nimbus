//
//  EmployeeBankDetailsService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

/// Protocol abstraction for fetching the authenticated employee's bank details.
public protocol EmployeeBankDetailsServiceProtocol: AnyObject {
    func fetchEmployeeBankDetails(
        completion: @escaping (Result<EmployeeBankDetailsResponse, NetworkError>) -> Void
    )
    func fetchEmployeeBankDetails() async throws -> EmployeeBankDetailsResponse
}

/// Concrete service calling `GET /GetEmployeeBankDetails` with Bearer authorization.
public final class EmployeeBankDetailsService: EmployeeBankDetailsServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchEmployeeBankDetails(
        completion: @escaping (Result<EmployeeBankDetailsResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getEmployeeBankDetails,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func fetchEmployeeBankDetails() async throws -> EmployeeBankDetailsResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchEmployeeBankDetails { result in
                continuation.resume(with: result)
            }
        }
    }
}
