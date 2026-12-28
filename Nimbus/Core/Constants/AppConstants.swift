//
//  AppConstants.swift
//  Nimbus
//
//  Created by Senior iOS Architect on 28/11/26.
//

import UIKit

/// Centralized application constants for the Nimbus module.
public enum AppConstants {
    
    // MARK: - Number Verification Rules
    
    public enum Verification {
        /// Default country dial code
        public static let defaultCountryCode = "+91"
        
        /// Default country ISO code
        public static let defaultCountryISO = "IN"
        
        /// Default country flag emoji
        public static let defaultCountryFlag = "🇮🇳"
        
        /// Standard phone number length for India
        public static let defaultPhoneNumberLength = 10
        
        /// Minimum allowable phone number length globally
        public static let minPhoneNumberLength = 7
        
        /// Maximum allowable phone number length globally
        public static let maxPhoneNumberLength = 15
        
        /// Expected length of the one-time password
        public static let otpLength = 6
        
        /// Countdown duration for OTP resend in seconds
        public static let resendCooldownSeconds = 60
        
        /// Maximum allowed resend attempts in a single session
        public static let maxResendAttempts = 3
        
        /// Fallback mock OTP for local simulation and testing
        public static let mockOTP = "123456"
    }
    
    // MARK: - UI Metrics & Dimensions
    
    public enum UI {
        /// Standard primary button height
        public static let primaryButtonHeight: CGFloat = 52.0
        
        /// Standard input textfield container height
        public static let inputFieldHeight: CGFloat = 56.0
        
        /// Individual OTP digit box size
        public static let otpBoxWidth: CGFloat = 48.0
        public static let otpBoxHeight: CGFloat = 56.0
        public static let otpBoxSpacing: CGFloat = 10.0
        
        /// Standard horizontal padding for screens
        public static let horizontalPadding: CGFloat = 24.0
        
        /// Standard vertical spacing between form groups
        public static let formSpacing: CGFloat = 24.0
        
        /// Standard corner radii
        public static let cornerRadiusSmall: CGFloat = 8.0
        public static let cornerRadiusMedium: CGFloat = 12.0
        public static let cornerRadiusLarge: CGFloat = 16.0
        public static let cornerRadiusPill: CGFloat = 26.0
        
        /// Standard animation durations
        public static let animationDurationFast: TimeInterval = 0.2
        public static let animationDurationStandard: TimeInterval = 0.35
    }
    
    // MARK: - User Facing Copy
    
    public enum Strings {
        // Number Verification Screen
        public static let verificationTitle = "Verify Your Number"
        public static let verificationSubtitle = "We'll send a 6-digit verification code to confirm your mobile number."
        public static let phonePlaceholder = "Phone Number"
        public static let sendCodeButton = "Get Verification Code"
        public static let termsNotice = "By continuing, you agree to Nimbus Terms of Service and Privacy Policy."
        
        // OTP Screen
        public static let otpTitle = "Enter Code"
        public static let otpSubtitlePrefix = "We sent a 6-digit verification code to "
        public static let editNumber = "Edit"
        public static let verifyButton = "Verify & Continue"
        public static let resendCode = "Resend Code"
        public static let resendCodeIn = "Resend code in "
        public static let didNotReceiveCode = "Didn't receive code? "
        
        // Validation Errors
        public static let emptyPhoneError = "Phone number cannot be empty."
        public static let invalidPhoneError = "Please enter a valid mobile number."
        public static let incompleteOTPError = "Please enter the complete 6-digit code."
        public static let invalidOTPError = "The verification code is invalid. Please try again."
        public static let generalError = "Something went wrong. Please try again later."
        
        // Company Selection & Session
        public static let companyListEmpty = "No companies available."
        public static let companySelectionLoading = "Configuring company workspace..."
        public static let companySelectionFailedTitle = "Company Selection Failed"
        public static let companySelectionMissingEmpCode = "Employee code is missing. Please sign in again."
        public static let companySelectionMissingCompanyID = "Invalid company selected. Please try another company."
        public static let companySelectionMissingToken = "Authentication token was not returned by the server."
        public static let sessionExpiredTitle = "Session Expired"
        public static let sessionExpiredMessage = "Your session has expired. Please sign in again."
        
        // Update Unit
        public static let unitLoading = "Fetching unit details..."
        public static let unitLocationUpdating = "Updating unit location..."
        public static let unitCodeRequiredTitle = "Unit Code Required"
        public static let unitCodeRequiredMessage = "Please enter a unit code."
        public static let unitNotFoundTitle = "Unit Not Found"
        public static let unitFetchFailedTitle = "Unable to Fetch Unit"
        public static let unitVerifyRequiredMessage = "Please verify a unit before updating its location."
        public static let unitLocationUpdateSuccessTitle = "Location Updated"
        public static let unitLocationUpdateSuccessMessage = "Unit location updated successfully."
        public static let unitLocationUpdateFailedTitle = "Update Failed"
        public static let unitLocationUpdatedPrefix = "Unit Location already updated: "
        public static let unitLocationUpdatedYes = "Yes"
        public static let unitLocationUpdatedNo = "No"
        public static let locationPermissionTitle = "Location Permission Required"
        public static let locationPermissionMessage = "Please allow location access in Settings to fetch your current location."
        public static let locationServicesDisabledTitle = "Location Services Disabled"
        public static let locationServicesDisabledMessage = "Please enable Location Services in Settings to detect your current location."
    }
    
    // MARK: - Session & Storage Keys
    
    public enum SessionKeys {
        public static let authToken = "Nimbus.AuthToken"
        public static let refreshToken = "Nimbus.RefreshToken"
        public static let tokenExpiresAt = "Nimbus.TokenExpiresAt"
        public static let compID = "Nimbus.CompID"
        public static let compName = "Nimbus.CompName"
        public static let empCode = "Nimbus.EmpCode"
        public static let userID = "Nimbus.UserID"
        public static let employeeName = "Nimbus.EmployeeName"
        public static let employeeGender = "Nimbus.EmployeeGender"
        public static let employeeRole = "Nimbus.EmployeeRole"
        public static let branchCode = "Nimbus.BranchCode"
        public static let regionCode = "Nimbus.RegionCode"
        public static let compLogo = "Nimbus.CompLogo"
        public static let essModuleAccess = "Nimbus.EssModuleAccess"
        public static let unitCode = "Nimbus.UnitCode"
        public static let unitLatitude = "Nimbus.UnitLatitude"
        public static let unitLongitude = "Nimbus.UnitLongitude"
        public static let unitLocation = "Nimbus.UnitLocation"
        public static let faceID = "Nimbus.FaceID"
        public static let rememberedUserID = "Nimbus.RememberedUserID"
        public static let rememberedPassword = "Nimbus.RememberedPassword"
        public static let deviceToken = "Nimbus.DeviceToken"
    }
    
    // MARK: - Face Recognition & Biometric Strings
    
    public enum Face {
        
        public enum Common {
            public static let ok = "OK"
            public static let cancel = "Cancel"
            public static let done = "Done"
            public static let retry = "Retry"
            public static let later = "Later"
            public static let error = "Error"
            public static let success = "Success"
            public static let alert = "Nimbus"
            public static let loading = "Loading..."
            public static let openSettings = "Open Settings"
            public static let registerNow = "Register Now"
            public static let positionFaceInOval = "Position face in oval"
        }
        
        public enum RegisterFace {
            public static let screenTitle = "Register Face"
            public static let screenSubtitle = "Please enter your employee code to start registration"
            public static let cardTitle = "Employee Verification"
            public static let empCodePlaceholder = "Please enter employee code"
            public static let verifyButtonTitle = "Verify Employee Code"
            public static let verifyingButtonTitle = "Verifying..."
            public static let emptyCodePrompt = "Please enter your employee code to start registration."
            public static let wrongEmployeeCode = "Invalid Employee Code. Please enter your correct employee code."
            
            public static let captureFaceButtonTitle = "Capture Face"
            public static let registerFaceButtonTitle = "Register Face"
            public static let retryScanButtonTitle = "Retry Scan"
            
            // Status Indicators
            public static let initialFacePrompt = "Place your face inside..."
            public static let detectingFace = "Detecting face"
            public static let faceDetectedReadyToCapture = "Face detected, ready to capture"
            public static let noFaceDetected = "Place your face inside..."
            public static func multipleFacesDetected(count: Int) -> String {
                return "Multiple faces detected (\(count)). Only 1 person allowed"
            }
            public static let multipleFacesGeneric = "Multiple faces detected. Only 1 person allowed"
            public static let capturingFace = "Capturing face..."
            public static let registeringFace = "Registering face..."
            public static let registeringButtonTitle = "Registering..."
            public static func capturingFaceProgress(current: Int, total: Int) -> String {
                return "Capturing face (\(current)/\(total))..."
            }
            public static let faceDetectedHoldStill = "Face detected - Hold still..."
            public static let faceDetected = "Face detected"
            public static let faceCapturedSuccess = "Face captured successfully!"
            public static let faceRegisteredSuccess = "Face registered successfully!"
            public static let faceMismatch = "Face does not match"
            
            // Info Card Prefixes
            public static func nameFormatted(_ name: String) -> String {
                return "Name : \(name)"
            }
            public static func empCodeFormatted(_ code: String) -> String {
                return "Employee Code : \(code)"
            }
            public static func fatherNameFormatted(_ name: String) -> String {
                return "Father's Name : \(name)"
            }
            
            // Alerts
            public static let registrationCompleteTitle = "Registration Complete"
            public static func registrationCompleteMessage(for name: String) -> String {
                return "Face ID has been successfully registered for \(name). You can now use Face Recognition for Punch In and Punch Out."
            }
            
            public static let faceAlreadyRegisteredTitle = "Face Already Registered"
            public static func faceAlreadyRegisteredMessage(name: String, code: String) -> String {
                return "Face ID is already registered for \(name) (\(code)). Would you like to update/re-register your face ID?"
            }
            public static let updateFaceId = "Update Face ID"
            
            public static let capturePromptTitle = "Face Detection"
            public static let capturePromptMessage = "Please position your face clearly inside the circular frame and tap 'Capture Face' before completing registration."
            
            public static let duplicateFaceTitle = "Duplicate Face Detected"
            
            public static let cameraPermissionTitle = "Camera Access Required"
            public static let cameraPermissionMessage = "Nimbus requires camera permission to capture your face for biometric attendance. Please enable it in Settings."
        }
        
        public enum Verification {
            public static let punchInTitle = "Punch In - Face Verification"
            public static let punchOutTitle = "Punch Out - Face Verification"
            public static let retryVerification = "Retry Verification"
            
            public static func userSubtitle(name: String, id: String) -> String {
                return "\(name) (\(id))"
            }
            
            public static func identityVerified(percentage: String) -> String {
                return "Identity Verified (\(percentage))"
            }
            
            public static func verificationFailed(percentage: String) -> String {
                return "Verification Failed (\(percentage))"
            }
            
            public static let verificationSuccessful = "Verification Successful"
            
            public static func capturingFrame(current: Int, total: Int) -> String {
                return "Capturing frame \(current) of \(total)"
            }
            
            public static let faceNotRegisteredTitle = "Face Not Registered"
            public static let faceNotRegisteredMessage = "No registered biometric profile was found for your account. Please complete face registration first."
        }
        
        public enum Attendance {
            public static let markAttendanceTitle = "Mark Attendance"
            public static let attendanceMarkedFrom = "Your attendance will be marked from"
            public static let punchIn = "Punch In"
            public static let punchOut = "Punch Out"
            public static let markPunchIn = "Mark Punch In"
            public static let markPunchOut = "Mark Punch Out"
            public static let clickHereToVerifyFace = "Click here to verify face"
            public static let pleaseVerifyFaceFirst = "Please verify your face first"
            
            public static let faceRegistrationRequiredTitle = "Face Registration Required"
            public static let faceRegistrationRequiredMessage = "To mark attendance securely, you must first register your face using the live camera."
            
            public static let faceRegisteredSuccessTitle = "Face Registered"
            public static let faceRegisteredSuccessMessage = "Your biometric face has been successfully registered. You can now punch attendance."
            
            public static func failedToMarkAttendance(reason: String) -> String {
                return "Failed to mark attendance: \(reason)"
            }
        }
        
        public enum Guidance {
            public static let holdStill = "Perfect! Hold still..."
            public static let placeFaceInFrame = "Place your face inside the frame"
            public static func multipleFaces(count: Int) -> String {
                return "Multiple faces detected (\(count)). Only 1 person allowed"
            }
            public static let moveCloser = "Move closer to the camera"
            public static let moveBack = "Move slightly back"
            public static let centerFace = "Center your face in the oval"
            public static let lookStraight = "Look straight at the camera"
            public static let openEyes = "Please open your eyes"
            public static let missingLandmarks = "Keep your entire face clearly visible"
            public static let notWithinFrame = "Keep your full face inside the circle"
            public static let returningToCenter = "Now look straight at the camera"
            public static let staticPhotoRejected = "Photo detected. Please show a live face"
        }
    }
}
