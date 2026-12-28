//
//  FaceRegistrationAPIService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation

public protocol FaceRegistrationAPIServiceProtocol: AnyObject {
    func registerFace(request: FaceRegistrationRequest,token: String?,completion: @escaping (Result<FaceRegistrationResponse, NetworkError>) -> Void
    )
    func registerFace(request: FaceRegistrationRequest,token: String?) async throws -> FaceRegistrationResponse
}

public final class FaceRegistrationAPIService: FaceRegistrationAPIServiceProtocol {

    private let apiService: APIServiceProtocol
    private let endpoint: String

    public init(
        apiService: APIServiceProtocol = NetworkManager.shared,
        endpoint: String = APIConstants.Environment.local.rawValue + APIConstants.Endpoints.faceRegistration) {
        self.apiService = apiService
        self.endpoint = endpoint
    }

    public func registerFace(request: FaceRegistrationRequest,token: String?,
        completion: @escaping (Result<FaceRegistrationResponse, NetworkError>) -> Void) {
        var headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json
        ]
        if let trimmedToken = token?.trimmingCharacters(in: .whitespacesAndNewlines),
           !trimmedToken.isEmpty {
            headers[APIConstants.Headers.authorization] = APIConstants.Headers.bearer(trimmedToken)
        }

        apiService.request(
            endpoint: endpoint,
            method: .post,
            headers: headers,
            bodyObject: request,
            authPolicy: .required,
            completion: completion
        )
    }

    public func registerFace(request: FaceRegistrationRequest,token: String?) async throws -> FaceRegistrationResponse {
        try await withCheckedThrowingContinuation { continuation in
            registerFace(request: request, token: token) { result in
                continuation.resume(with: result)
            }
        }
    }
}
