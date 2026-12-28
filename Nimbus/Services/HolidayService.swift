//
//  HolidayService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 15/12/26.
//

import Foundation

/// Protocol abstraction for holiday management API operations.
public protocol HolidayServiceProtocol: AnyObject {
    func fetchHolidayStates(completion: @escaping (Result<HolidayStatesResponse, NetworkError>) -> Void)
    func fetchHolidayStates() async throws -> HolidayStatesResponse
    func fetchHolidayCalendar(stateCode: Int?,completion: @escaping (Result<HolidayCalendarResponse, NetworkError>) -> Void)
    func fetchHolidayCalendar(stateCode: Int?) async throws -> HolidayCalendarResponse
}

/// Concrete service fetching holiday states and holiday calendars with automatic Bearer authentication.
public final class HolidayService: HolidayServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func fetchHolidayStates(completion: @escaping (Result<HolidayStatesResponse, NetworkError>) -> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(endpoint: APIConstants.Endpoints.getHolidayStates,method: .get,headers: headers,body: nil,authPolicy: .required,completion: completion)
    }

    public func fetchHolidayStates() async throws -> HolidayStatesResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchHolidayStates { result in
                continuation.resume(with: result)
            }
        }
    }

    public func fetchHolidayCalendar(stateCode: Int?,completion: @escaping (Result<HolidayCalendarResponse, NetworkError>) -> Void) {
        var components = URLComponents()
        components.path = APIConstants.Endpoints.getHolidayCalendar
        if let stateCode = stateCode {
            components.queryItems = [URLQueryItem(name: "stateCode", value: String(stateCode))]
        }
        let endpoint = components.string ?? APIConstants.Endpoints.getHolidayCalendar
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]

        apiService.request(endpoint: endpoint,method: .get,headers: headers,body: nil,authPolicy: .required,completion: completion)
    }

    public func fetchHolidayCalendar(stateCode: Int?) async throws -> HolidayCalendarResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchHolidayCalendar(stateCode: stateCode) { result in
                continuation.resume(with: result)
            }
        }
    }
}
