//
//  ProfileModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 02/12/26.
//

import UIKit

/// Verification state for an employee document with semantic badge styling.
public enum ProfileDocumentStatus {
    case verified
    case pending
    case rejected
    
    public var title: String {
        switch self {
        case .verified: return "Verified"
        case .pending: return "Pending"
        case .rejected: return "Rejected"
        }
    }
    
    public var textColor: UIColor {
        switch self {
        case .verified: return AppColors.approvedGreen
        case .pending: return AppColors.amberText
        case .rejected: return AppColors.highText
        }
    }
    
    public var backgroundColor: UIColor {
        switch self {
        case .verified: return AppColors.approveBackground
        case .pending: return AppColors.amberBackground
        case .rejected: return AppColors.highBackground
        }
    }
}

/// Represents a quick verification summary item displayed in the profile collection view.
public struct ProfileVerificationItem {
    public let title: String
    public let imageName: String
    public let status: ProfileDocumentStatus
    
    public init(
        title: String,
        imageName: String,
        status: ProfileDocumentStatus
    ) {
        self.title = title
        self.imageName = imageName
        self.status = status
    }
}

/// Represents a single employee document item displayed in the profile documents list.
public struct ProfileDocumentItem {
    public let id: String
    public let title: String
    public let subtitle: String
    public let image: String
    
    public init(
        id: String,
        title: String,
        subtitle: String,
        image: String
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.image = image
    }
}

/// Represents the employee profile details displayed on the Profile screen.
public struct EmployeeProfile {
    public let initials: String
    public let fullName: String
    public let employeeCode: String
    public let roleTitle: String
    public let probationStatus: String
    public let department: String
    public let reportingManager: String
    public let dateOfJoining: String
    public let employmentType: String
    public let status: String
    public let confirmationDate: String
    public let office: String
    public let email: String
    public let mobile: String
    public let address: String
    public let panNumber: String
    public let aadhaarNumber: String
    public let photoURL: String?

    public init(
        initials: String,
        fullName: String,
        employeeCode: String,
        roleTitle: String,
        probationStatus: String,
        department: String,
        reportingManager: String,
        dateOfJoining: String,
        employmentType: String,
        status: String,
        confirmationDate: String,
        office: String,
        email: String,
        mobile: String,
        address: String,
        panNumber: String,
        aadhaarNumber: String,
        photoURL: String? = nil
    ) {
        self.initials = initials
        self.fullName = fullName
        self.employeeCode = employeeCode
        self.roleTitle = roleTitle
        self.probationStatus = probationStatus
        self.department = department
        self.reportingManager = reportingManager
        self.dateOfJoining = dateOfJoining
        self.employmentType = employmentType
        self.status = status
        self.confirmationDate = confirmationDate
        self.office = office
        self.email = email
        self.mobile = mobile
        self.address = address
        self.panNumber = panNumber
        self.aadhaarNumber = aadhaarNumber
        self.photoURL = photoURL
    }
    
    public var designationSubtitle: String {
        let code = employeeCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let role = roleTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !code.isEmpty && code != "-" && !role.isEmpty && role != "-" {
            return "\(code) · \(role)"
        }
        if !role.isEmpty && role != "-" {
            return role
        }
        if !code.isEmpty && code != "-" {
            return code
        }
        return "-"
    }
}
