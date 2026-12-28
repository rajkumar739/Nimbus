//
//  EmployeeFamilyService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import Foundation

/// Protocol abstraction for fetching the authenticated employee's family details.
public protocol EmployeeFamilyServiceProtocol: AnyObject {
    func fetchEmployeeFamily(
        completion: @escaping (Result<EmployeeFamilyResponse, NetworkError>) -> Void
    )
    func fetchEmployeeFamily() async throws -> EmployeeFamilyResponse
}

/// Concrete service calling `GET /GetEmployeeFamily` with Bearer authorization.
public final class EmployeeFamilyService: EmployeeFamilyServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchEmployeeFamily(
        completion: @escaping (Result<EmployeeFamilyResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getEmployeeFamily,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func fetchEmployeeFamily() async throws -> EmployeeFamilyResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchEmployeeFamily { result in
                continuation.resume(with: result)
            }
        }
    }
}
