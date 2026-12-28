//
//  UnitService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

/// Protocol abstraction for unit lookup and update API operations.
public protocol UnitServiceProtocol: AnyObject {
    func fetchUnits(unitCode: String?,completion: @escaping (Result<UnitListResponse, NetworkError>) -> Void)
    func fetchUnits(unitCode: String?) async throws -> UnitListResponse

    func updateUnitLocation(request: UpdateUnitLocationRequest,completion: @escaping (Result<UpdateUnitLocationResponse, NetworkError>) -> Void)
    func updateUnitLocation(request: UpdateUnitLocationRequest) async throws -> UpdateUnitLocationResponse
}

public extension UnitServiceProtocol {
    func fetchUnits(completion: @escaping (Result<UnitListResponse, NetworkError>) -> Void) {
        fetchUnits(unitCode: nil, completion: completion)}

    func fetchUnits() async throws -> UnitListResponse {
        try await fetchUnits(unitCode: nil)
    }
}
public final class UnitService: UnitServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService}

    public func fetchUnits(unitCode: String?,completion: @escaping (Result<UnitListResponse, NetworkError>) -> Void) {
        var components = URLComponents()
        components.path = APIConstants.Endpoints.getUnit
        if let trimmedCode = unitCode?.trimmingCharacters(in: .whitespacesAndNewlines),
           !trimmedCode.isEmpty {
            components.queryItems = [URLQueryItem(name: "UnitCode", value: trimmedCode)]
        }
        let endpoint = components.string ?? APIConstants.Endpoints.getUnit

        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll]
        apiService.request(endpoint: endpoint,method: .get,headers: headers,body: nil,authPolicy: .required,completion: completion)
    }

    public func fetchUnits(unitCode: String?) async throws -> UnitListResponse {
        try await withCheckedThrowingContinuation { continuation in
            fetchUnits(unitCode: unitCode) { result in
                continuation.resume(with: result)
            }
        }
    }

    public func updateUnitLocation(request: UpdateUnitLocationRequest,completion: @escaping (Result<UpdateUnitLocationResponse, NetworkError>)-> Void) {
        let headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll,
            APIConstants.Headers.contentType: APIConstants.Headers.json]

        apiService.request(endpoint: APIConstants.Endpoints.updateUnitLocation,method: .post,headers: headers,bodyObject: request,authPolicy: .required,completion: completion)
    }

    public func updateUnitLocation(request: UpdateUnitLocationRequest) async throws -> UpdateUnitLocationResponse {
        try await withCheckedThrowingContinuation { continuation in
            updateUnitLocation(request: request) { result in
                continuation.resume(with: result)
            }
        }
    }
}
