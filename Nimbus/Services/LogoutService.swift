//
//  LogoutService.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

public protocol LogoutServiceProtocol: AnyObject {
    func logout(empCode: String, token: String?, completion: @escaping (Result<LogoutResponse, NetworkError>) -> Void)
}

public final class LogoutService: LogoutServiceProtocol {

    private let apiService: APIServiceProtocol

    public init(apiService: APIServiceProtocol = NetworkManager.shared) {
        self.apiService = apiService
    }

    public func logout(empCode: String, token: String?, completion: @escaping (Result<LogoutResponse, NetworkError>) -> Void) {
        var components = URLComponents()
        components.path = APIConstants.Endpoints.logOut
        components.queryItems = [URLQueryItem(name: "EmpCode", value: empCode)]
        let endpoint = components.string ?? "\(APIConstants.Endpoints.logOut)?EmpCode=\(empCode)"

        var headers: [String: String] = [
            APIConstants.Headers.accept: APIConstants.Headers.acceptAll
        ]
        if let token = token?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty {
            headers[APIConstants.Headers.authorization] = APIConstants.Headers.bearer(token)
        }

        apiService.request(
            endpoint: endpoint,
            method: .post,
            headers: headers,
            body: nil,
            authPolicy: .required,
            completion: completion
        )
    }
}
