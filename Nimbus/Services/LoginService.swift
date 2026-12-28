//
//  LoginService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 09/12/26.
//

import Foundation

public protocol LoginServiceProtocol: AnyObject {
    func login(request: LoginRequest,completion: @escaping (Result<LoginResponse, NetworkError>) -> Void)
    func login(request: LoginRequest) async throws -> LoginResponse
}

public final class LoginService: LoginServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService}

    public func login(request: LoginRequest,completion: @escaping (Result<LoginResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.login,
            method: .post,
            headers: headers,
            bodyObject: request,
            authPolicy: .none,
            completion: completion
        )
    }

    public func login(request: LoginRequest) async throws -> LoginResponse {
        try await withCheckedThrowingContinuation { continuation in
            login(request: request) { result in
                continuation.resume(with: result)
            }
        }
    }
}
