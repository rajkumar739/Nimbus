//
//  NetworkManager.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

/// Concrete, thread-safe network manager implementing `APIServiceProtocol`.
/// Centralizes URLSession configuration, Bearer token injection, token expiry / 401 handling,
/// response decoding, and error translation.
public final class NetworkManager: APIServiceProtocol {

    // MARK: - Singleton & Initialization

    public static let shared = NetworkManager()

    private let session: URLSession
    private let sessionManager: SessionManagerProtocol
    private let jsonDecoder: JSONDecoder

    public init(
        session: URLSession? = nil,
        sessionManager: SessionManagerProtocol = SessionManager.shared
    ) {
        if let session = session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = APIConstants.Configuration.requestTimeout
            config.timeoutIntervalForResource = APIConstants.Configuration.resourceTimeout
            config.waitsForConnectivity = true
            self.session = URLSession(configuration: config)
        }

        self.sessionManager = sessionManager
        self.jsonDecoder = JSONDecoder()
        self.jsonDecoder.keyDecodingStrategy = .convertFromSnakeCase
        self.jsonDecoder.dateDecodingStrategy = .iso8601
    }

    // MARK: - Request Builder

    private func buildURLRequest(
        endpoint: String,
        method: HTTPMethod,
        customHeaders: [String: String]?,
        body: Data?,
        authPolicy: APIAuthPolicy
    ) throws -> URLRequest {
        let fullURLString: String
        if endpoint.hasPrefix("http://") || endpoint.hasPrefix("https://") {
            fullURLString = endpoint
        } else {
            let trimmedBase = APIConstants.baseURL.hasSuffix("/")
                ? String(APIConstants.baseURL.dropLast())
                : APIConstants.baseURL
            let normalizedEndpoint = endpoint.hasPrefix("/") ? endpoint : "/\(endpoint)"
            fullURLString = trimmedBase + normalizedEndpoint
        }

        guard let url = URL(string: fullURLString) else {
            throw NetworkError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue

        // Default standard headers
        request.setValue(APIConstants.Headers.json, forHTTPHeaderField: APIConstants.Headers.contentType)
        request.setValue(APIConstants.Headers.json, forHTTPHeaderField: APIConstants.Headers.accept)
        request.setValue(APIConstants.Headers.iOSPlatform, forHTTPHeaderField: APIConstants.Headers.platform)
        request.setValue(APIConstants.Headers.defaultVersion, forHTTPHeaderField: APIConstants.Headers.clientVersion)

        // Merge custom headers before auth resolution so explicit overrides are respected
        customHeaders?.forEach { key, value in
            request.setValue(value, forHTTPHeaderField: key)
        }

        try attachAuthorizationIfNeeded(to: &request, authPolicy: authPolicy)

        request.httpBody = body
        return request
    }

    private func attachAuthorizationIfNeeded(
        to request: inout URLRequest,
        authPolicy: APIAuthPolicy
    ) throws {
        let hasExplicitAuthorization = request.value(forHTTPHeaderField: APIConstants.Headers.authorization)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .isEmpty == false

        switch authPolicy {
        case .none:
            return

        case .optional:
            guard !hasExplicitAuthorization,
                  let token = sessionManager.authToken,
                  !sessionManager.isTokenExpired else {
                return
            }
            request.setValue(
                APIConstants.Headers.bearer(token),
                forHTTPHeaderField: APIConstants.Headers.authorization
            )

        case .required:
            if hasExplicitAuthorization {
                return
            }
            guard let token = sessionManager.authToken else {
                sessionManager.handleUnauthorizedSession(reason: AppConstants.Strings.sessionExpiredMessage)
                throw NetworkError.unauthorized
            }
            guard !sessionManager.isTokenExpired else {
                sessionManager.handleUnauthorizedSession(reason: AppConstants.Strings.sessionExpiredMessage)
                throw NetworkError.tokenExpired
            }
            request.setValue(
                APIConstants.Headers.bearer(token),
                forHTTPHeaderField: APIConstants.Headers.authorization
            )
        }
    }

    // MARK: - Completion-based Request

    public func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod,
        headers: [String: String]? = nil,
        body: Data? = nil,
        authPolicy: APIAuthPolicy = .required,
        completion: @escaping (Result<T, NetworkError>) -> Void
    ) {
        let urlRequest: URLRequest
        do {
            urlRequest = try buildURLRequest(
                endpoint: endpoint,
                method: method,
                customHeaders: headers,
                body: body,
                authPolicy: authPolicy
            )
        } catch let error as NetworkError {
            DispatchQueue.main.async { completion(.failure(error)) }
            return
        } catch {
            DispatchQueue.main.async { completion(.failure(.invalidRequest)) }
            return
        }

        let startTime = CFAbsoluteTimeGetCurrent()
        NetworkLogger.logRequest(urlRequest)

        let task = session.dataTask(with: urlRequest) { [weak self] data, response, error in
            guard let self = self else { return }
            let duration = CFAbsoluteTimeGetCurrent() - startTime
            NetworkLogger.logResponse(
                request: urlRequest,
                response: response,
                data: data,
                error: error,
                duration: duration
            )

            if let error = error as NSError? {
                let mappedError = self.mapURLError(error)
                DispatchQueue.main.async { completion(.failure(mappedError)) }
                return
            }

            let result: Result<T, NetworkError>
            do {
                let decoded: T = try self.processResponse(
                    data: data,
                    response: response,
                    urlRequest: urlRequest,
                    authPolicy: authPolicy
                )
                result = .success(decoded)
            } catch let networkError as NetworkError {
                result = .failure(networkError)
            } catch {
                result = .failure(.unknown(description: error.localizedDescription))
            }

            DispatchQueue.main.async { completion(result) }
        }

        task.resume()
    }

    // MARK: - Async/Await Request

    public func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod,
        headers: [String: String]? = nil,
        body: Data? = nil,
        authPolicy: APIAuthPolicy = .required
    ) async throws -> T {
        let urlRequest = try buildURLRequest(
            endpoint: endpoint,
            method: method,
            customHeaders: headers,
            body: body,
            authPolicy: authPolicy
        )

        let startTime = CFAbsoluteTimeGetCurrent()
        NetworkLogger.logRequest(urlRequest)

        do {
            let (data, response) = try await session.data(for: urlRequest)
            let duration = CFAbsoluteTimeGetCurrent() - startTime
            NetworkLogger.logResponse(
                request: urlRequest,
                response: response,
                data: data,
                error: nil,
                duration: duration
            )

            return try processResponse(
                data: data,
                response: response,
                urlRequest: urlRequest,
                authPolicy: authPolicy
            )
        } catch let networkError as NetworkError {
            throw networkError
        } catch let urlError as NSError where urlError.domain == NSURLErrorDomain {
            let duration = CFAbsoluteTimeGetCurrent() - startTime
            NetworkLogger.logResponse(
                request: urlRequest,
                response: nil,
                data: nil,
                error: urlError,
                duration: duration
            )
            throw mapURLError(urlError)
        } catch {
            let duration = CFAbsoluteTimeGetCurrent() - startTime
            NetworkLogger.logResponse(
                request: urlRequest,
                response: nil,
                data: nil,
                error: error,
                duration: duration
            )
            throw NetworkError.unknown(description: error.localizedDescription)
        }
    }

    // MARK: - Response Processing & Error Mapping Helpers

    private func processResponse<T: Decodable>(
        data: Data?,
        response: URLResponse?,
        urlRequest: URLRequest,
        authPolicy: APIAuthPolicy
    ) throws -> T {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.unknown(description: "No HTTP response received")
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw parseHTTPError(
                statusCode: httpResponse.statusCode,
                data: data,
                authPolicy: authPolicy
            )
        }

        guard let data = data, !data.isEmpty else {
            throw NetworkError.decodingError(description: "Empty response body returned by server")
        }

        do {
            return try jsonDecoder.decode(T.self, from: data)
        } catch {
            NetworkLogger.logDecodingError(error, for: urlRequest, data: data)
            throw NetworkError.decodingError(description: error.localizedDescription)
        }
    }

    private func mapURLError(_ error: NSError) -> NetworkError {
        switch error.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost:
            return .noInternetConnection
        case NSURLErrorTimedOut:
            return .timeout
        default:
            return .unknown(description: error.localizedDescription)
        }
    }

    private func parseHTTPError(
        statusCode: Int,
        data: Data?,
        authPolicy: APIAuthPolicy
    ) -> NetworkError {
        var serverMessage: String? = nil

        if let data = data,
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            serverMessage = json["message"] as? String
                ?? json["responseMessage"] as? String
                ?? json["error"] as? String
        }

        switch statusCode {
        case 400:
            return .serverError(statusCode: statusCode, message: serverMessage ?? "Bad request")
        case 401:
            if authPolicy == .required {
                sessionManager.handleUnauthorizedSession(
                    reason: serverMessage ?? AppConstants.Strings.sessionExpiredMessage
                )
            }
            return .unauthorized
        case 422:
            return .invalidOTP
        case 429:
            return .rateLimitExceeded(retryAfter: 60)
        case 500...599:
            return .serverError(statusCode: statusCode, message: serverMessage ?? "Internal server error")
        default:
            return .serverError(statusCode: statusCode, message: serverMessage)
        }
    }
}
