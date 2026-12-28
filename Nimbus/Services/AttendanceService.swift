//
//  AttendanceService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 16/12/26.
//

import Foundation

/// Protocol abstraction for attendance status, check-in, and check-out API operations.
public protocol AttendanceServiceProtocol: AnyObject {
    func getAttendanceStatus(completion: @escaping (Result<AttendanceStatusResponse, NetworkError>) -> Void)
    func getAttendanceStatus() async throws -> AttendanceStatusResponse

    func getAttendanceHistory(fromDate: String, toDate: String, completion: @escaping (Result<AttendanceHistoryResponse, NetworkError>) -> Void)
    func getAttendanceHistory(fromDate: String, toDate: String) async throws -> AttendanceHistoryResponse

    func checkIn(request: CheckInRequest, completion: @escaping (Result<CheckInResponse, NetworkError>) -> Void)
    func checkIn(request: CheckInRequest) async throws -> CheckInResponse

    func checkOut(request: CheckOutRequest, completion: @escaping (Result<CheckOutResponse, NetworkError>) -> Void)
    func checkOut(request: CheckOutRequest) async throws -> CheckOutResponse
}

/// Concrete service calling `GET /GetAttendanceStatus`, `GET /GetAttendanceHistory`, `POST /CheckIn`, and `POST /CheckOut` via `APIServiceProtocol` with Bearer auth.
public final class AttendanceService: AttendanceServiceProtocol {

    private let apiService: APIServiceProtocol
    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func getAttendanceStatus(completion: @escaping (Result<AttendanceStatusResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.getAttendanceStatus,
            method: .get,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func getAttendanceStatus() async throws -> AttendanceStatusResponse {
        try await withCheckedThrowingContinuation { continuation in
            getAttendanceStatus { result in
                continuation.resume(with: result)
            }
        }
    }

    public func getAttendanceHistory(
        fromDate: String,
        toDate: String,
        completion: @escaping (Result<AttendanceHistoryResponse, NetworkError>) -> Void
    ) {
        var components = URLComponents()
        components.path = APIConstants.Endpoints.getAttendanceHistory
        components.queryItems = [
            URLQueryItem(name: "fromDate", value: fromDate.trimmingCharacters(in: .whitespacesAndNewlines)),
            URLQueryItem(name: "toDate", value: toDate.trimmingCharacters(in: .whitespacesAndNewlines))
        ]
        let endpoint = components.string ?? APIConstants.Endpoints.getAttendanceHistory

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

    public func getAttendanceHistory(fromDate: String, toDate: String) async throws -> AttendanceHistoryResponse {
        try await withCheckedThrowingContinuation { continuation in
            getAttendanceHistory(fromDate: fromDate, toDate: toDate) { result in
                continuation.resume(with: result)
            }
        }
    }

    public func checkIn(request: CheckInRequest, completion: @escaping (Result<CheckInResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json
        ]

        apiService.request(
            endpoint: APIConstants.Endpoints.checkIn,
            method: .post,
            headers: headers,
            bodyObject: request,
            authPolicy: .required,
            completion: completion
        )
    }

    public func checkIn(request: CheckInRequest) async throws -> CheckInResponse {
        try await withCheckedThrowingContinuation { continuation in
            checkIn(request: request) { result in
                continuation.resume(with: result)
            }
        }
    }

    public func checkOut(request: CheckOutRequest, completion: @escaping (Result<CheckOutResponse, NetworkError>) -> Void) {
        var components = URLComponents()
        components.path = APIConstants.Endpoints.checkOut
        components.queryItems = [
            URLQueryItem(name: "Latitude", value: String(request.latitude)),
            URLQueryItem(name: "Longitude", value: String(request.longitude)),
            URLQueryItem(name: "Location", value: request.location)
        ]
        let endpoint = components.string ?? APIConstants.Endpoints.checkOut

        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: endpoint,
            method: .post,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }

    public func checkOut(request: CheckOutRequest) async throws -> CheckOutResponse {
        try await withCheckedThrowingContinuation { continuation in
            checkOut(request: request) { result in
                continuation.resume(with: result)
            }
        }
    }
}
