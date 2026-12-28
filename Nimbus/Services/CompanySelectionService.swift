//
//  CompanySelectionService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

/// Protocol abstraction for company database selection API operations.
public protocol CompanySelectionServiceProtocol: AnyObject {
    func selectCompany(request: CompanyDatabaseRequest,completion: @escaping (Result<CompanyDatabaseResponse, NetworkError>) -> Void)
    func selectCompany(request: CompanyDatabaseRequest) async throws -> CompanyDatabaseResponse
}

/// Concrete service calling `POST /api/auth/GetCompanyDataBase` via `APIServiceProtocol`.
public final class CompanySelectionService: CompanySelectionServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func selectCompany(request: CompanyDatabaseRequest,completion: @escaping (Result<CompanyDatabaseResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getCompanyDatabase,
            method: .post,
            headers: headers,
            bodyObject: request,
            authPolicy: .optional,
            completion: completion
        )
    }

    public func selectCompany(request: CompanyDatabaseRequest) async throws -> CompanyDatabaseResponse {
        try await withCheckedThrowingContinuation { continuation in
            selectCompany(request: request) { result in
                continuation.resume(with: result)
            }
        }
    }
}
