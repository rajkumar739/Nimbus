//
//  APIConstants.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import Foundation

public enum APIConstants {
    
    // MARK: - Environments
    
    public enum Environment: String {
        case local = "http://160.25.111.38:84"  
//        case development = "http://160.25.111.38:84/"
        case staging = "https://staging-api.nimbus.app"
        case production = "https://api.nimbus.app"
        
        var baseURL: String {
            return self.rawValue
        }
    }
    
    public static var currentEnvironment: Environment = .local
    
    public static var baseURL: String {
        return currentEnvironment.baseURL
    }
    
    // MARK: - Endpoints/Users/canticletechnologies/Documents/iOSProject/Nimbus/Nimbus/Core/Constants/APIConstants.swift
    
    public enum Endpoints {
        // MARK: - Auth
        
        public static let login = "/api/auth/login"
        public static let getCompanyDatabase = "/api/auth/GetCompanyDataBase"
        public static let appVersion = "/api/auth/APPVersion"
        public static let logOut =  "/api/auth/logout"
        public static let faceRegistration = "/api/auth/FaceRegistration"
        
        // MARK: - Unit
        
        public static let getUnit = "/GetUnit"
        public static let updateUnitLocation = "/UpdateUnitLocation"
        
        // MARK: - Holiday
        
        public static let getHolidayStates = "/GetHolidayStates"
        public static let getHolidayCalendar = "/GetHolidayCalendar"
        
        // MARK: - Employee Events
        
        public static let getEmployeeEvents = "/GetEmployeeEvents"
        
        // MARK: - Employee Profile
        
        public static let getEmployeeJobProfile = "/GetEmployeeJobProfile"
        public static let getEmployeeBankDetails = "/GetEmployeeBankDetails"
        public static let getEmployeeCommunication = "/GetEmployeeCommunication"
        public static let getEmployeePhysicalDetails = "/GetEmployeePhysicalDetails"
        public static let getEmployeeFamily = "/GetEmployeeFamily"
        public static let getEmployeeIdentification = "/GetEmployeeIdentification"
        
        // MARK: - Leave
        
        public static let applyLeave = "/ApplyLeave"
        public static let getEmployeeLeave = "/GetEmployeeLeave"
        public static let getEmployeeCalendar = "/GetEmployeeCalendar"
        public static let getEmployeeLeaveHistory = "/GetEmployeeLeaveHistory"
        
        // MARK: - Regularization
        
        public static let applyRegularization = "/ApplyRegularization"
        public static let getMyRegularizationRequests = "/GetMyRegularizationRequests"
        public static let getPendingRegularizations = "/GetPendingRegularizations"
        public static let processRegularization = "/ProcessRegularization"
        
        // MARK: - Attendance
        
        public static let checkIn = "/CheckIn"
        public static let checkOut = "/CheckOut"
        public static let getAttendanceStatus = "/GetAttendanceStatus"
        public static let getAttendanceHistory = "/GetAttendanceHistory"
        
        // MARK: - Phone Verification
        public static let sendOTP = "/api/v1/auth/phone/send-otp"
        public static let verifyOTP = "/api/v1/auth/phone/verify-otp"
        public static let resendOTP = "/api/v1/auth/phone/resend-otp"
    }
    
    // MARK: - HTTP Headers
    
    public enum Headers {
        public static let contentType = "Content-Type"
        public static let accept = "Accept"
        public static let authorization = "Authorization"
        public static let clientVersion = "X-Client-Version"
        public static let platform = "X-Platform"
        public static let deviceId = "X-Device-Id"
        
        public static let json = "application/json"
        public static let acceptAll = "*/*"
        public static let iOSPlatform = "iOS"
        public static let defaultVersion = "1.0.0"
        public static let bearerPrefix = "Bearer "
        
        public static func bearer(_ token: String) -> String {
            return "\(bearerPrefix)\(token)"
        }

        public static func multipartFormData(boundary: String) -> String {
            return "multipart/form-data; boundary=\(boundary)"
        }
    }
    
    // MARK: - Networking Parameters
    
    public enum Configuration {
        public static let requestTimeout: TimeInterval = 30.0
        public static let resourceTimeout: TimeInterval = 60.0
    }
}
