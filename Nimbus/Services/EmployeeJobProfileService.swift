//
//  EmployeeJobProfileService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

/// Protocol abstraction for fetching the authenticated employee's job profile.
public protocol EmployeeJobProfileServiceProtocol: AnyObject {
    func fetchEmployeeJobProfile(
        completion: @escaping (Result<EmployeeJobProfileResponse, NetworkError>) -> Void
    )
    func fetchEmployeeJobProfile() async throws -> EmployeeJobProfileResponse
}

/// Concrete service calling `GET /GetEmployeeJobProfile` with Bearer authorization.
public final class EmployeeJobProfileService: EmployeeJobProfileServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchEmployeeJobProfile(
        completion: @escaping (Result<EmployeeJobProfileResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getEmployeeJobProfile,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func fetchEmployeeJobProfile() async throws -> EmployeeJobProfileResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchEmployeeJobProfile { result in
                continuation.resume(with: result)
            }
        }
    }
}
