//
//  EmployeeEventsService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 15/12/26.
//

import Foundation

/// Supported employee dashboard event types for `GET /GetEmployeeEvents`.
public enum EmployeeEventType: String, CaseIterable, Equatable {
    case birthday = "Birthday"
    case wedding = "Wedding"
    case workAnniversary = "Work Anniversary"
    case newMember = "New-Member"
}

public protocol EmployeeEventsServiceProtocol: AnyObject {
    func fetchEmployeeEvents(unitCode: Int,eventType: String,completion: @escaping (Result<EmployeeEventsResponse, NetworkError>) -> Void)
    func fetchEmployeeEvents(unitCode: Int, eventType: String) async throws -> EmployeeEventsResponse
}

public extension EmployeeEventsServiceProtocol {
    func fetchBirthdays(unitCode: Int = 0,completion: @escaping (Result<EmployeeEventsResponse, NetworkError>) -> Void) {
        fetchEmployeeEvents(unitCode: unitCode,eventType: EmployeeEventType.birthday.rawValue,completion: completion)
    }
    func fetchBirthdays(unitCode: Int = 0) async throws -> EmployeeEventsResponse {
        try await fetchEmployeeEvents(unitCode: unitCode,eventType: EmployeeEventType.birthday.rawValue)
    }
}

/// Concrete service fetching employee events (e.g. Birthdays) with automatic Bearer authentication.
public final class EmployeeEventsService: EmployeeEventsServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchEmployeeEvents(unitCode: Int,eventType: String,completion: @escaping (Result<EmployeeEventsResponse, NetworkError>) -> Void) {
        var components = URLComponents()
        components.path = APIConstants.Endpoints.getEmployeeEvents
        components.queryItems = [
            URLQueryItem(name: "unitCode", value: String(unitCode)),
            URLQueryItem(name: "eventType", value: eventType)
        ]
        let endpoint = components.string ?? APIConstants.Endpoints.getEmployeeEvents

        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(
            endpoint: endpoint,method: .get,headers: headers,body: nil,authPolicy: .required,completion: completion)
    }

    public func fetchEmployeeEvents(unitCode: Int,eventType: String) async throws -> EmployeeEventsResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchEmployeeEvents(unitCode: unitCode, eventType: eventType) { result in
                continuation.resume(with: result)
            }
        }
    }
}
