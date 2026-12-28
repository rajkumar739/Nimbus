//
//  RegularizationService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 18/12/26.
//

import Foundation

/// Protocol abstraction for attendance regularization API operations.
public protocol RegularizationServiceProtocol: AnyObject {
    func applyRegularization(
        request: ApplyRegularizationRequest,
        completion: @escaping (Result<ApplyRegularizationResponse, NetworkError>) -> Void
    )
    func applyRegularization(request: ApplyRegularizationRequest) async throws -> ApplyRegularizationResponse

    func getMyRegularizationRequests(
        completion: @escaping (Result<MyRegularizationRequestsResponse, NetworkError>) -> Void
    )
    func getMyRegularizationRequests() async throws -> MyRegularizationRequestsResponse

    func getPendingRegularizations(
        approvalStatus: String?,
        completion: @escaping (Result<PendingRegularizationsResponse, NetworkError>) -> Void
    )
    func getPendingRegularizations(approvalStatus: String?) async throws -> PendingRegularizationsResponse

    func processRegularization(
        request: ProcessRegularizationRequest,
        completion: @escaping (Result<ProcessRegularizationResponse, NetworkError>) -> Void
    )
    func processRegularization(request: ProcessRegularizationRequest) async throws -> ProcessRegularizationResponse
}

/// Concrete service calling regularization endpoints via `APIServiceProtocol` with Bearer auth.
public final class RegularizationService: RegularizationServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func applyRegularization(
        request: ApplyRegularizationRequest,
        completion: @escaping (Result<ApplyRegularizationResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.applyRegularization,
            method: .post,
            headers: headers,
            bodyObject: request,
            authPolicy: .required,
            completion: completion
        )
    }

    public func applyRegularization(request: ApplyRegularizationRequest) async throws -> ApplyRegularizationResponse {
        try await withCheckedThrowingContinuation { continuation in
            applyRegularization(request: request) { result in
                continuation.resume(with: result)
            }
        }
    }

    public func getMyRegularizationRequests(
        completion: @escaping (Result<MyRegularizationRequestsResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getMyRegularizationRequests,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func getMyRegularizationRequests() async throws -> MyRegularizationRequestsResponse {
        try await withCheckedThrowingContinuation { continuation in
            getMyRegularizationRequests { result in
                continuation.resume(with: result)
            }
        }
    }

    public func getPendingRegularizations(
        approvalStatus: String? = nil,
        completion: @escaping (Result<PendingRegularizationsResponse, NetworkError>) -> Void
    ) {
        var components = URLComponents()
        components.path = APIConstants.Endpoints.getPendingRegularizations
        if let trimmedStatus = approvalStatus?.trimmingCharacters(in: .whitespacesAndNewlines),
           !trimmedStatus.isEmpty {
            components.queryItems = [
                URLQueryItem(name: "approvalStatus", value: trimmedStatus)
            ]
        }
        let endpoint = components.string ?? APIConstants.Endpoints.getPendingRegularizations

        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: endpoint,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func getPendingRegularizations(approvalStatus: String? = nil) async throws -> PendingRegularizationsResponse {
        try await withCheckedThrowingContinuation { continuation in
            getPendingRegularizations(approvalStatus: approvalStatus) { result in
                continuation.resume(with: result)
            }
        }
    }

    public func processRegularization(
        request: ProcessRegularizationRequest,
        completion: @escaping (Result<ProcessRegularizationResponse, NetworkError>) -> Void
    ) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.processRegularization,
            method: .post,
            headers: headers,
            bodyObject: request,
            authPolicy: .required,
            completion: completion
        )
    }

    public func processRegularization(request: ProcessRegularizationRequest) async throws -> ProcessRegularizationResponse {
        try await withCheckedThrowingContinuation { continuation in
            processRegularization(request: request) { result in
                continuation.resume(with: result)
            }
        }
    }
}
