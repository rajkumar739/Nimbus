//
//  MoreModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import Foundation

public struct LogoutResponse: Codable, Equatable {
    public let code: Int?
    public let success: Bool?
    public let message: String?
    public let responseCode: String?
    public let responseMessage: String?

    public var resolvedMessage: String? {
        return message ?? responseMessage
    }
}
