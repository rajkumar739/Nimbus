//
//  SplashService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 09/12/26.
//

import Foundation

/// Protocol abstraction for splash / app version API operations.
public protocol SplashServiceProtocol: AnyObject {
    func fetchAppVersion(completion: @escaping (Result<AppVersionResponse, NetworkError>) -> Void)
    func fetchAppVersion() async throws -> AppVersionResponse
}

/// Concrete implementation of `SplashServiceProtocol` backed by `APIServiceProtocol`.
public final class SplashService: SplashServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchAppVersion(completion: @escaping (Result<AppVersionResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.appVersion,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .none,
            completion: completion
        )
    }

    public func fetchAppVersion() async throws -> AppVersionResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchAppVersion { result in
                continuation.resume(with: result)
            }
        }
    }
}
