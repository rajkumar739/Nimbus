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
    func getEmployeeLeaveHistory(
        year: Int,
        unitCode: Int,
        status: String,
        completion: @escaping (Result<EmployeeLeaveHistoryResponse, NetworkError>) -> Void
    )
    func getEmployeeLeaveHistory(year: Int, unitCode: Int, status: String) async throws -> EmployeeLeaveHistoryResponse
    func getEmployeeCalendar(fromDate: String, toDate: String, completion: @escaping (Result<EmployeeCalendarResponse, NetworkError>) -> Void)
    func getEmployeeCalendar(fromDate: String, toDate: String) async throws -> EmployeeCalendarResponse
    func applyLeave(request: ApplyLeaveRequest,completion: @escaping (Result<ApplyLeaveResponse, NetworkError>) -> Void)
    func applyLeave(request: ApplyLeaveRequest) async throws -> ApplyLeaveResponse
}

public extension LeaveServiceProtocol {
    func getEmployeeLeaveHistory(
        year: Int = -1,
        unitCode: Int = -1,
        status: String = "All",
        completion: @escaping (Result<EmployeeLeaveHistoryResponse, NetworkError>) -> Void
    ) {
        getEmployeeLeaveHistory(year: year, unitCode: unitCode, status: status, completion: completion)
    }

    func getEmployeeLeaveHistory(
        year: Int = -1,
        unitCode: Int = -1,
        status: String = "All"
    ) async throws -> EmployeeLeaveHistoryResponse {
        try await getEmployeeLeaveHistory(year: year, unitCode: unitCode, status: status)
    }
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

    public func getEmployeeLeaveHistory(
        year: Int = -1,
        unitCode: Int = -1,
        status: String = "All",
        completion: @escaping (Result<EmployeeLeaveHistoryResponse, NetworkError>) -> Void
    ) {
        let trimmedStatus = status.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedStatus = trimmedStatus.isEmpty ? "All" : trimmedStatus

        var components = URLComponents()
        components.path = APIConstants.Endpoints.getEmployeeLeaveHistory
        components.queryItems = [
            URLQueryItem(name: "year", value: String(year)),
            URLQueryItem(name: "unitcode", value: String(unitCode)),
            URLQueryItem(name: "status", value: resolvedStatus)
        ]
        let endpoint = components.string ?? APIConstants.Endpoints.getEmployeeLeaveHistory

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

    public func getEmployeeLeaveHistory(
        year: Int = -1,
        unitCode: Int = -1,
        status: String = "All"
    ) async throws -> EmployeeLeaveHistoryResponse {
        try await withCheckedThrowingContinuation { continuation in
            getEmployeeLeaveHistory(year: year, unitCode: unitCode, status: status) { result in
                continuation.resume(with: result)
            }
        }
    }

    public func getEmployeeCalendar(
        fromDate: String,
        toDate: String,
        completion: @escaping (Result<EmployeeCalendarResponse, NetworkError>) -> Void
    ) {
        var components = URLComponents()
        components.path = APIConstants.Endpoints.getEmployeeCalendar
        components.queryItems = [
            URLQueryItem(name: "fromDate", value: fromDate.trimmingCharacters(in: .whitespacesAndNewlines)),
            URLQueryItem(name: "toDate", value: toDate.trimmingCharacters(in: .whitespacesAndNewlines))
        ]
        let endpoint = components.string ?? APIConstants.Endpoints.getEmployeeCalendar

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

    public func getEmployeeCalendar(fromDate: String, toDate: String) async throws -> EmployeeCalendarResponse {
        try await withCheckedThrowingContinuation { continuation in
            getEmployeeCalendar(fromDate: fromDate, toDate: toDate) { result in
                continuation.resume(with: result)
            }
        }
    }

    public func applyLeave(request: ApplyLeaveRequest,completion: @escaping (Result<ApplyLeaveResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.applyLeave,
            method: .post,
            headers: headers,
            multipartFormData: request.makeMultipartFormData(),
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
