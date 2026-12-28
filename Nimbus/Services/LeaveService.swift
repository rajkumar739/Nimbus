//
//  LeaveService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation

/// Protocol abstraction for leave management API operations.
public protocol LeaveServiceProtocol: AnyObject {
    func getEmployeeLeave(completion: @escaping (Result<EmployeeLeaveResponse, NetworkError>) -> Void)
    func getEmployeeLeave() async throws -> EmployeeLeaveResponse
    func applyLeave(request: ApplyLeaveRequest,completion: @escaping (Result<ApplyLeaveResponse, NetworkError>) -> Void)
    func applyLeave(request: ApplyLeaveRequest) async throws -> ApplyLeaveResponse
}

/// Concrete service calling leave endpoints via `APIServiceProtocol` with Bearer auth.
public final class LeaveService: LeaveServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func getEmployeeLeave(completion: @escaping (Result<EmployeeLeaveResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getEmployeeLeave,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func getEmployeeLeave() async throws -> EmployeeLeaveResponse {
        try await withCheckedThrowingContinuation { continuation in
            getEmployeeLeave { result in
                continuation.resume(with: result)
            }
        }
    }

    public func applyLeave(request: ApplyLeaveRequest,completion: @escaping (Result<ApplyLeaveResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.applyLeave,
            method: .post,
            headers: headers,
            bodyObject: request,
            authPolicy: .required,
            completion: completion
        )
    }

    public func applyLeave(request: ApplyLeaveRequest) async throws -> ApplyLeaveResponse {
        try await withCheckedThrowingContinuation { continuation in
            applyLeave(request: request) { result in
                continuation.resume(with: result)
            }
        }
    }
}
