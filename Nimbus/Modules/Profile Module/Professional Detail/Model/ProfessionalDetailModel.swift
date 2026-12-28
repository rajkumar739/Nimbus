//
//  ProfessionalDetailModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Professional Detail UI Display Model

public struct ProfessionalDetailDisplayModel: Equatable {
    public let clientName: String
    public let unitName: String
    public let branchName: String
    public let zonalOffice: String
    public let employeeType: String
    public let department: String
    public let designation: String
    public let band: String
    public let gradeLevel: String
    public let jobType: String
    public let pfMembershipDate: String
    public let esiZone: String
    public let esiMembershipDate: String
    public let pfNumber: String
    public let esiNumber: String

    public init(
        clientName: String,
        unitName: String,
        branchName: String,
        zonalOffice: String,
        employeeType: String,
        department: String,
        designation: String,
        band: String,
        gradeLevel: String,
        jobType: String,
        pfMembershipDate: String,
        esiZone: String,
        esiMembershipDate: String,
        pfNumber: String,
        esiNumber: String
    ) {
        self.clientName = clientName
        self.unitName = unitName
        self.branchName = branchName
        self.zonalOffice = zonalOffice
        self.employeeType = employeeType
        self.department = department
        self.designation = designation
        self.band = band
        self.gradeLevel = gradeLevel
        self.jobType = jobType
        self.pfMembershipDate = pfMembershipDate
        self.esiZone = esiZone
        self.esiMembershipDate = esiMembershipDate
        self.pfNumber = pfNumber
        self.esiNumber = esiNumber
    }
}
