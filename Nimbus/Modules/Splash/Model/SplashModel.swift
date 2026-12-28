//
//  SplashModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 09/12/26.
//

import Foundation

// MARK: - App Version Response

public struct AppVersionResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let version: String?
    public let appVersion: String?
    public let iosVersion: String?
    public let minVersion: String?
    public let forceUpdate: Bool?
    public let isForceUpdate: Bool?
    public let updateUrl: String?
    public let data: AppVersionData?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        version: String? = nil,
        appVersion: String? = nil,
        iosVersion: String? = nil,
        minVersion: String? = nil,
        forceUpdate: Bool? = nil,
        isForceUpdate: Bool? = nil,
        updateUrl: String? = nil,
        data: AppVersionData? = nil) {
        self.success = success
        self.message = message
        self.version = version
        self.appVersion = appVersion
        self.iosVersion = iosVersion
        self.minVersion = minVersion
        self.forceUpdate = forceUpdate
        self.isForceUpdate = isForceUpdate
        self.updateUrl = updateUrl
        self.data = data
    }

    public var resolvedVersion: String? {
        return iosVersion ?? appVersion ?? version ?? data?.iosVersion ?? data?.appVersion ?? data?.version
    }

    public var isForceUpdateRequired: Bool {
        return forceUpdate ?? isForceUpdate ?? data?.forceUpdate ?? data?.isForceUpdate ?? false
    }

    public var resolvedUpdateURL: String? {
        return updateUrl ?? data?.updateUrl
    }
}

public struct AppVersionData: Codable, Equatable {
    public let version: String?
    public let appVersion: String?
    public let iosVersion: String?
    public let minVersion: String?
    public let forceUpdate: Bool?
    public let isForceUpdate: Bool?
    public let updateUrl: String?

    public init(
        version: String? = nil,
        appVersion: String? = nil,
        iosVersion: String? = nil,
        minVersion: String? = nil,
        forceUpdate: Bool? = nil,
        isForceUpdate: Bool? = nil,
        updateUrl: String? = nil
    ) {
        self.version = version
        self.appVersion = appVersion
        self.iosVersion = iosVersion
        self.minVersion = minVersion
        self.forceUpdate = forceUpdate
        self.isForceUpdate = isForceUpdate
        self.updateUrl = updateUrl
    }
}
