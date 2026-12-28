//
//  LocationManager.swift
//  Nimbus
//
//  Created by Canticle Technologies on 10/12/26.
//

import CoreLocation
import Foundation
import MapKit

public struct CurrentLocationInfo: Equatable {
    public let latitude: Double
    public let longitude: Double
    public let address: String?

    public init(latitude: Double, longitude: Double, address: String? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
    }

    public var formattedCoordinates: String {
        return String(format: "%.6f, %.6f", latitude, longitude)
    }
}

public enum LocationError: LocalizedError, Equatable {
    case servicesDisabled
    case permissionDenied
    case unableToFetchLocation(String)

    public var errorDescription: String? {
        switch self {
        case .servicesDisabled:
            return AppConstants.Strings.locationServicesDisabledMessage
        case .permissionDenied:
            return AppConstants.Strings.locationPermissionMessage
        case .unableToFetchLocation(let message):
            return message.isEmpty ? "Unable to determine your current location." : message
        }
    }
}

public protocol LocationServiceProtocol: AnyObject {
    var authorizationStatus: CLAuthorizationStatus { get }
    func requestWhenInUseAuthorizationIfNeeded()
    func requestCurrentLocation(completion: @escaping (Result<CurrentLocationInfo, LocationError>) -> Void)
}

/// Centralized CoreLocation wrapper managing location authorization prompts and one-shot location lookups.
public final class LocationManager: NSObject, LocationServiceProtocol {

    public static let shared = LocationManager()

    private let clLocationManager: CLLocationManager
    private var activeGeocodingRequest: MKReverseGeocodingRequest?
    private var pendingCompletions: [(Result<CurrentLocationInfo, LocationError>) -> Void] = []
    private var isFetchingLocation = false

    public override init() {
        self.clLocationManager = CLLocationManager()
        super.init()
        self.clLocationManager.delegate = self
        self.clLocationManager.desiredAccuracy = kCLLocationAccuracyBest
    }

    public var authorizationStatus: CLAuthorizationStatus {
        return clLocationManager.authorizationStatus
    }

    public func requestWhenInUseAuthorizationIfNeeded() {
        if authorizationStatus == .notDetermined {
            clLocationManager.requestWhenInUseAuthorization()
        }
    }

    public func requestCurrentLocation(completion: @escaping (Result<CurrentLocationInfo, LocationError>) -> Void) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            guard CLLocationManager.locationServicesEnabled() else {
                completion(.failure(.servicesDisabled))
                return
            }

            switch self.authorizationStatus {
            case .notDetermined:
                self.pendingCompletions.append(completion)
                self.clLocationManager.requestWhenInUseAuthorization()

            case .restricted, .denied:
                completion(.failure(.permissionDenied))

            case .authorizedWhenInUse, .authorizedAlways:
                self.pendingCompletions.append(completion)
                self.startSingleLocationRequest()

            @unknown default:
                completion(.failure(.permissionDenied))
            }
        }
    }

    private func startSingleLocationRequest() {
        guard !isFetchingLocation else { return }
        isFetchingLocation = true
        clLocationManager.requestLocation()
    }

    private func completePending(with result: Result<CurrentLocationInfo, LocationError>) {
        isFetchingLocation = false
        let callbacks = pendingCompletions
        pendingCompletions.removeAll()
        DispatchQueue.main.async {
            callbacks.forEach { $0(result) }
        }
    }

    private func resolveAddress(for location: CLLocation) {
        let lat = location.coordinate.latitude
        let lng = location.coordinate.longitude

        activeGeocodingRequest?.cancel()
        guard let request = MKReverseGeocodingRequest(location: location) else {
            completePending(with: .success(CurrentLocationInfo(latitude: lat, longitude: lng, address: nil)))
            return
        }

        activeGeocodingRequest = request
        request.getMapItems { [weak self] mapItems, _ in
            guard let self = self else { return }
            self.activeGeocodingRequest = nil
            let mapItem = mapItems?.first
            let formattedAddress = mapItem?.address?.fullAddress
                ?? mapItem?.addressRepresentations?.fullAddress(includingRegion: true, singleLine: true)
            let info = CurrentLocationInfo(
                latitude: lat,
                longitude: lng,
                address: formattedAddress
            )
            self.completePending(with: .success(info))
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {

    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            if !pendingCompletions.isEmpty {
                startSingleLocationRequest()
            }
        case .denied, .restricted:
            if !pendingCompletions.isEmpty {
                completePending(with: .failure(.permissionDenied))
            }
        case .notDetermined:
            break
        @unknown default:
            if !pendingCompletions.isEmpty {
                completePending(with: .failure(.permissionDenied))
            }
        }
    }

    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            completePending(with: .failure(.unableToFetchLocation("No location coordinate received.")))
            return
        }
        resolveAddress(for: location)
    }

    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if let clError = error as? CLError, clError.code == .denied {
            completePending(with: .failure(.permissionDenied))
            return
        }
        completePending(with: .failure(.unableToFetchLocation(error.localizedDescription)))
    }
}
