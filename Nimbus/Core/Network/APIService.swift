//
//  APIService.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

/// Supported HTTP methods
public enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}

/// Controls how `APIServiceProtocol` attaches and validates Bearer authorization tokens.
public enum APIAuthPolicy {
    /// Requires a valid, non-expired JWT token from `SessionManager` and attaches `Bearer <token>`.
    case required
    /// Attaches `Bearer <token>` if a valid token is available, but allows unauthenticated requests.
    case optional
    /// Never attaches an `Authorization` header automatically (used by public auth endpoints).
    case none
}

/// Network service protocol defining the API contract.
/// Enables dependency injection, unit testing, and mock implementations.
public protocol APIServiceProtocol: AnyObject {

    /// Executes a network request using completion handler callback.
    func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod,
        headers: [String: String]?,
        body: Data?,
        authPolicy: APIAuthPolicy,
        completion: @escaping (Result<T, NetworkError>) -> Void
    )

    /// Executes a network request using modern Swift concurrency (async/await).
    func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod,
        headers: [String: String]?,
        body: Data?,
        authPolicy: APIAuthPolicy
    ) async throws -> T
}

// MARK: - Default Helper Extensions

public extension APIServiceProtocol {

    /// Default completion-based request defaulting to `.required` Bearer token handling.
    func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod,
        headers: [String: String]? = nil,
        body: Data? = nil,
        completion: @escaping (Result<T, NetworkError>) -> Void
    ) {
        request(
            endpoint: endpoint,
            method: method,
            headers: headers,
            body: body,
            authPolicy: .required,
            completion: completion
        )
    }

    /// Default async/await request defaulting to `.required` Bearer token handling.
    func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod,
        headers: [String: String]? = nil,
        body: Data? = nil
    ) async throws -> T {
        return try await request(
            endpoint: endpoint,
            method: method,
            headers: headers,
            body: body,
            authPolicy: .required
        )
    }

    /// Convenience helper for requests with an `Encodable` body.
    func request<T: Decodable, B: Encodable>(
        endpoint: String,
        method: HTTPMethod,
        headers: [String: String]? = nil,
        bodyObject: B?,
        authPolicy: APIAuthPolicy = .required,
        completion: @escaping (Result<T, NetworkError>) -> Void
    ) {
        var bodyData: Data? = nil
        if let bodyObject = bodyObject {
            do {
                bodyData = try JSONEncoder().encode(bodyObject)
            } catch {
                completion(.failure(.invalidRequest))
                return
            }
        }
        request(
            endpoint: endpoint,
            method: method,
            headers: headers,
            body: bodyData,
            authPolicy: authPolicy,
            completion: completion
        )
    }

    /// Async/await convenience helper for requests with an `Encodable` body.
    func request<T: Decodable, B: Encodable>(
        endpoint: String,
        method: HTTPMethod,
        headers: [String: String]? = nil,
        bodyObject: B?,
        authPolicy: APIAuthPolicy = .required
    ) async throws -> T {
        var bodyData: Data? = nil
        if let bodyObject = bodyObject {
            do {
                bodyData = try JSONEncoder().encode(bodyObject)
            } catch {
                throw NetworkError.invalidRequest
            }
        }
        return try await request(
            endpoint: endpoint,
            method: method,
            headers: headers,
            body: bodyData,
            authPolicy: authPolicy
        )
    }

    /// Convenience helper for `multipart/form-data` requests.
    func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod = .post,
        headers: [String: String]? = nil,
        multipartFormData: MultipartFormData,
        authPolicy: APIAuthPolicy = .required,
        completion: @escaping (Result<T, NetworkError>) -> Void
    ) {
        var mergedHeaders = headers ?? [:]
        mergedHeaders[APIConstants.Headers.contentType] = multipartFormData.contentTypeHeader
        request(
            endpoint: endpoint,
            method: method,
            headers: mergedHeaders,
            body: multipartFormData.encoded(),
            authPolicy: authPolicy,
            completion: completion
        )
    }

    /// Async/await convenience helper for `multipart/form-data` requests.
    func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod = .post,
        headers: [String: String]? = nil,
        multipartFormData: MultipartFormData,
        authPolicy: APIAuthPolicy = .required
    ) async throws -> T {
        var mergedHeaders = headers ?? [:]
        mergedHeaders[APIConstants.Headers.contentType] = multipartFormData.contentTypeHeader
        return try await request(
            endpoint: endpoint,
            method: method,
            headers: mergedHeaders,
            body: multipartFormData.encoded(),
            authPolicy: authPolicy
        )
    }
}
