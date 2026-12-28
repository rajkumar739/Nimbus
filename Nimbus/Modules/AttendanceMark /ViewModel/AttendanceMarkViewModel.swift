//
//  AttendanceMarkViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 17/12/26.
//

import CoreLocation
import UIKit

public struct AttendancePunchStatusDisplay: Equatable {
    public let text: String
    public let dotColor: UIColor
    public let textColor: UIColor
    public let backgroundColor: UIColor
    public let isPunchedIn: Bool
    public let isPunchedOut: Bool

    public init(
        text: String,
        dotColor: UIColor,
        textColor: UIColor,
        backgroundColor: UIColor,
        isPunchedIn: Bool,
        isPunchedOut: Bool = false
    ) {
        self.text = text
        self.dotColor = dotColor
        self.textColor = textColor
        self.backgroundColor = backgroundColor
        self.isPunchedIn = isPunchedIn
        self.isPunchedOut = isPunchedOut
    }

    public static let inactive = AttendancePunchStatusDisplay(
        text: "Inactive",
        dotColor: AppColors.dangerRed,
        textColor: AppColors.highText,
        backgroundColor: AppColors.errorBackground,
        isPunchedIn: false,
        isPunchedOut: false
    )

    public static let punchedIn = AttendancePunchStatusDisplay(
        text: "Punched In",
        dotColor: AppColors.successGreen,
        textColor: AppColors.approvedGreen,
        backgroundColor: AppColors.approveBackground.withAlphaComponent(0.65),
        isPunchedIn: true,
        isPunchedOut: false
    )

    public static let punchedOut = AttendancePunchStatusDisplay(
        text: "Punched Out",
        dotColor: AppColors.amberText,
        textColor: AppColors.amberText,
        backgroundColor: AppColors.amberBackground,
        isPunchedIn: false,
        isPunchedOut: true
    )
}

public protocol AttendanceMarkViewModelProtocol: AnyObject {
    var selectedMode: AttendanceMode { get set }
    var modeDisplayText: String { get }
    var headerTitleText: String { get }
    var isLoading: Bool { get }
    var loadingMessage: String { get }
    var attendanceStatusData: AttendanceStatusData? { get }
    var punchStatusDisplay: AttendancePunchStatusDisplay { get }
    var onLoadingStateChanged: ((Bool) -> Void)? { get set }
    var onStatusUpdated: (() -> Void)? { get set }
    var onPunchInSuccess: ((String) -> Void)? { get set }
    var onPunchOutSuccess: ((String) -> Void)? { get set }
    var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)? { get set }
    func setManualPunchedInFallback(_ isPunchedIn: Bool)
    func fetchAttendanceStatus()
    func punchIn(with locationInfo: CurrentLocationInfo?)
    func punchOut(with locationInfo: CurrentLocationInfo?)
}

public final class AttendanceMarkViewModel: AttendanceMarkViewModelProtocol {

    // MARK: - Dependencies

    private let attendanceService: AttendanceServiceProtocol
    private let locationService: LocationServiceProtocol
    private let sessionManager: SessionManagerProtocol
    private let userDefaults: UserDefaults

    // MARK: - Public State

    public var selectedMode: AttendanceMode = .office
    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingStateChanged?(isLoading)
        }
    }
    public private(set) var loadingMessage: String = "Loading..."
    public private(set) var attendanceStatusData: AttendanceStatusData?
    private var manualPunchedInFallback: Bool?
    private var hasCompletedPunchOutFallback: Bool = false
    private var isStatusFetching: Bool = false

    public var modeDisplayText: String {
        selectedMode.modePillText
    }

    public var headerTitleText: String {
        selectedMode.headerTitleText
    }

    public var punchStatusDisplay: AttendancePunchStatusDisplay {
        if let data = attendanceStatusData {
            return Self.resolvePunchStatusDisplay(from: data)
        }
        if hasCompletedPunchOutFallback {
            return .punchedOut
        }
        if let fallback = manualPunchedInFallback {
            return fallback ? .punchedIn : .inactive
        }
        return .inactive
    }

    // MARK: - Constants

    private enum Constants {
        static let allowedCheckInRadiusMeters: CLLocationDistance = 500.0
    }

    private struct DailyAttendanceState: Codable {
        var isCheckedIn: Bool
        var checkInTimestamp: TimeInterval?
        var checkOutTimestamp: TimeInterval?
    }

    // MARK: - Bindings

    public var onLoadingStateChanged: ((Bool) -> Void)?
    public var onStatusUpdated: (() -> Void)?
    public var onPunchInSuccess: ((String) -> Void)?
    public var onPunchOutSuccess: ((String) -> Void)?
    public var onErrorOccurred: ((_ title: String, _ message: String, _ requiresReauthentication: Bool) -> Void)?

    // MARK: - Initialization

    public init(
        selectedMode: AttendanceMode = .office,
        attendanceService: AttendanceServiceProtocol = AttendanceService(),
        locationService: LocationServiceProtocol = LocationManager.shared,
        sessionManager: SessionManagerProtocol = SessionManager.shared,
        userDefaults: UserDefaults = .standard
    ) {
        self.selectedMode = selectedMode
        self.attendanceService = attendanceService
        self.locationService = locationService
        self.sessionManager = sessionManager
        self.userDefaults = userDefaults
    }

    // MARK: - Actions

    public func setManualPunchedInFallback(_ isPunchedIn: Bool) {
        manualPunchedInFallback = isPunchedIn
        if isPunchedIn {
            hasCompletedPunchOutFallback = false
        }
    }

    public func fetchAttendanceStatus() {
        guard !isStatusFetching else { return }

        isStatusFetching = true
        attendanceService.getAttendanceStatus { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.isStatusFetching = false

                switch result {
                case .success(let response):
                    if response.isBusinessSuccess {
                        self.attendanceStatusData = response.data
                        self.onStatusUpdated?()
                    } else {
                        self.onStatusUpdated?()
                        let message = response.resolvedMessage ?? AppConstants.Strings.generalError
                        self.onErrorOccurred?("Attendance Status", message, false)
                    }

                case .failure(let error):
                    self.onStatusUpdated?()
                    if error.isAuthenticationFailure {
                        self.sessionManager.clearSession()
                        self.onErrorOccurred?(
                            AppConstants.Strings.sessionExpiredTitle,
                            error.localizedDescription,
                            true
                        )
                    } else {
                        self.onErrorOccurred?("Attendance Status", error.localizedDescription, false)
                    }
                }
            }
        }
    }

    public func punchIn(with locationInfo: CurrentLocationInfo?) {
        guard !isLoading else { return }

        if selectedMode == .office, resolvedUnitSessionData() == nil {
            return
        }

        resolveValidLocation(from: locationInfo) { [weak self] validLocation in
            self?.performCheckIn(with: validLocation)
        }
    }

    public func punchOut(with locationInfo: CurrentLocationInfo?) {
        guard !isLoading else { return }

        resolveValidLocation(from: locationInfo) { [weak self] validLocation in
            self?.performCheckOut(with: validLocation)
        }
    }

    // MARK: - Helpers

    private func resolveValidLocation(
        from locationInfo: CurrentLocationInfo?,
        onResolved: @escaping (CurrentLocationInfo) -> Void
    ) {
        if let locationInfo = locationInfo, isValidCoordinate(locationInfo) {
            onResolved(locationInfo)
            return
        }

        loadingMessage = "Fetching current location..."
        isLoading = true
        locationService.requestCurrentLocation { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                switch result {
                case .success(let fetchedInfo):
                    guard self.isValidCoordinate(fetchedInfo) else {
                        self.isLoading = false
                        self.onErrorOccurred?(
                            "Location Unavailable",
                            "Unable to determine valid GPS coordinates for your current location. Please try again.",
                            false
                        )
                        return
                    }
                    onResolved(fetchedInfo)

                case .failure(let error):
                    self.isLoading = false
                    self.onErrorOccurred?("Location Unavailable", error.localizedDescription, false)
                }
            }
        }
    }

    private func performCheckIn(with locationInfo: CurrentLocationInfo) {
        let resolvedUnitCode: String?
        if selectedMode == .office {
            guard let unitData = resolvedUnitSessionData() else {
                isLoading = false
                return
            }

            let userLocation = CLLocation(latitude: locationInfo.latitude, longitude: locationInfo.longitude)
            let unitLocation = CLLocation(latitude: unitData.coordinate.latitude, longitude: unitData.coordinate.longitude)
            let distanceInMeters = userLocation.distance(from: unitLocation)

            guard distanceInMeters <= Constants.allowedCheckInRadiusMeters else {
                isLoading = false
                let distanceText = Self.formattedDistance(distanceInMeters)
                let unitLocationName = sessionManager.unitLocation?.trimmingCharacters(in: .whitespacesAndNewlines)
                let unitDescriptor = (unitLocationName?.isEmpty == false)
                    ? "your assigned unit (\(unitLocationName!))"
                    : "your assigned unit"
                onErrorOccurred?(
                    "Outside Check-In Area",
                    "You are \(distanceText) away from \(unitDescriptor). Check-in is allowed only within \(Int(Constants.allowedCheckInRadiusMeters)) meters.",
                    false
                )
                return
            }

            resolvedUnitCode = String(unitData.unitCode)
        } else {
            resolvedUnitCode = nil
        }

        let request = CheckInRequest(
            unitCode: resolvedUnitCode,
            attendanceType: selectedMode.apiAttendanceType,
            latitude: locationInfo.latitude,
            longitude: locationInfo.longitude,
            location: resolvedLocationString(from: locationInfo)
        )

        loadingMessage = "Punching in..."
        if !isLoading {
            isLoading = true
        }

        attendanceService.checkIn(request: request) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.isLoading = false

                switch result {
                case .success(let response):
                    if response.isBusinessSuccess {
                        self.manualPunchedInFallback = true
                        self.hasCompletedPunchOutFallback = false
                        self.attendanceStatusData = nil
                        self.saveDailyAttendanceState(isCheckedIn: true)
                        let message = response.resolvedMessage ?? "Punched in successfully."
                        self.onStatusUpdated?()
                        self.onPunchInSuccess?(message)
                        self.fetchAttendanceStatus()
                    } else {
                        let errorMessage = response.resolvedMessage ?? AppConstants.Strings.generalError
                        self.onErrorOccurred?("Punch In Failed", errorMessage, false)
                    }

                case .failure(let error):
                    self.handleAttendanceFailure(title: "Punch In Failed", error: error)
                }
            }
        }
    }

    private func performCheckOut(with locationInfo: CurrentLocationInfo) {
        let request = CheckOutRequest(
            latitude: locationInfo.latitude,
            longitude: locationInfo.longitude,
            location: resolvedLocationString(from: locationInfo)
        )

        loadingMessage = "Punching out..."
        if !isLoading {
            isLoading = true
        }

        attendanceService.checkOut(request: request) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.isLoading = false

                switch result {
                case .success(let response):
                    if response.isBusinessSuccess {
                        self.manualPunchedInFallback = false
                        self.hasCompletedPunchOutFallback = true
                        self.attendanceStatusData = nil
                        self.saveDailyAttendanceState(isCheckedIn: false)
                        let message = response.resolvedMessage ?? "Punched out successfully."
                        self.onStatusUpdated?()
                        self.onPunchOutSuccess?(message)
                        self.fetchAttendanceStatus()
                    } else {
                        let errorMessage = response.resolvedMessage ?? AppConstants.Strings.generalError
                        self.onErrorOccurred?("Punch Out Failed", errorMessage, false)
                    }

                case .failure(let error):
                    self.handleAttendanceFailure(title: "Punch Out Failed", error: error)
                }
            }
        }
    }

    private func handleAttendanceFailure(title: String, error: NetworkError) {
        if error.isAuthenticationFailure {
            sessionManager.clearSession()
            onErrorOccurred?(
                AppConstants.Strings.sessionExpiredTitle,
                error.localizedDescription,
                true
            )
        } else {
            onErrorOccurred?(title, error.localizedDescription, false)
        }
    }

    private func resolvedUnitSessionData() -> (unitCode: Int, coordinate: CLLocationCoordinate2D)? {
        guard let unitCode = sessionManager.unitCode ?? sessionManager.currentSession?.unitCode else {
            onErrorOccurred?(
                "Check-In Failed",
                "Unit code is not available in your session. Please select your company again.",
                false
            )
            return nil
        }

        let unitLat = sessionManager.unitLatitude ?? sessionManager.currentSession?.unitLatitude
        let unitLng = sessionManager.unitLongitude ?? sessionManager.currentSession?.unitLongitude
        guard let latitude = unitLat,
              let longitude = unitLng,
              latitude.isFinite,
              longitude.isFinite,
              !(latitude == 0 && longitude == 0) else {
            onErrorOccurred?(
                "Unit Location Unavailable",
                "Unit location coordinates are missing or invalid. Please update the unit location or contact your administrator before checking in.",
                false
            )
            return nil
        }

        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        guard CLLocationCoordinate2DIsValid(coordinate) else {
            onErrorOccurred?(
                "Unit Location Unavailable",
                "Unit location coordinates are missing or invalid. Please update the unit location or contact your administrator before checking in.",
                false
            )
            return nil
        }

        return (unitCode: unitCode, coordinate: coordinate)
    }

    private static func formattedDistance(_ meters: CLLocationDistance) -> String {
        let roundedMeters = Int(meters.rounded())
        if roundedMeters >= 1000 {
            let kilometers = meters / 1000.0
            return String(format: "%.2f km (%d meters)", kilometers, roundedMeters)
        }
        return "\(roundedMeters) meters"
    }

    private func saveDailyAttendanceState(isCheckedIn: Bool) {
        guard let empCode = sessionManager.empCode?.trimmingCharacters(in: .whitespacesAndNewlines),
              !empCode.isEmpty else {
            return
        }
        let compID = sessionManager.compID ?? 0
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        let dayKey = formatter.string(from: Date())
        let key = "Nimbus.AttendanceState.\(compID).\(empCode).\(dayKey)"

        var state: DailyAttendanceState
        if let existingData = userDefaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(DailyAttendanceState.self, from: existingData) {
            state = decoded
        } else {
            state = DailyAttendanceState(isCheckedIn: false, checkInTimestamp: nil, checkOutTimestamp: nil)
        }

        let now = Date().timeIntervalSince1970
        state.isCheckedIn = isCheckedIn
        if isCheckedIn {
            state.checkInTimestamp = now
        } else {
            state.checkOutTimestamp = now
        }

        if let encoded = try? JSONEncoder().encode(state) {
            userDefaults.set(encoded, forKey: key)
        }
    }

    private func isValidCoordinate(_ locationInfo: CurrentLocationInfo) -> Bool {
        let coordinate = CLLocationCoordinate2D(latitude: locationInfo.latitude, longitude: locationInfo.longitude)
        guard CLLocationCoordinate2DIsValid(coordinate) else { return false }
        return abs(locationInfo.latitude) > 0.0001 || abs(locationInfo.longitude) > 0.0001
    }

    private func resolvedLocationString(from locationInfo: CurrentLocationInfo) -> String {
        let trimmedAddress = locationInfo.address?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmedAddress?.isEmpty == false)
            ? trimmedAddress!
            : locationInfo.formattedCoordinates
    }

    private static func resolvePunchStatusDisplay(from data: AttendanceStatusData) -> AttendancePunchStatusDisplay {
        let rawStatus = data.punchStatus?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let normalized = rawStatus.lowercased()

        switch normalized {
        case "punchedin", "checkedin", "punched_in", "checked_in":
            return .punchedIn
        case "punchedout", "checkedout", "punched_out", "checked_out":
            return .punchedOut
        case "notpunchedin", "notcheckedin", "not_punched_in", "not_checked_in":
            return AttendancePunchStatusDisplay(
                text: "Not Checked In",
                dotColor: AppColors.dangerRed,
                textColor: AppColors.highText,
                backgroundColor: AppColors.errorBackground,
                isPunchedIn: false,
                isPunchedOut: false
            )
        case "":
            if data.canPunchOut == true {
                return .punchedIn
            }
            if data.canPunchIn == false,
               let checkOut = data.checkOutTime?.trimmingCharacters(in: .whitespacesAndNewlines),
               !checkOut.isEmpty {
                return .punchedOut
            }
            return .inactive
        default:
            return AttendancePunchStatusDisplay(
                text: rawStatus,
                dotColor: AppColors.royalBlue,
                textColor: AppColors.royalBlue,
                backgroundColor: AppColors.textBackground,
                isPunchedIn: data.canPunchOut == true,
                isPunchedOut: false
            )
        }
    }
}
