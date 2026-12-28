//
//  DocumentModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 24/12/26.
//

import Foundation

// MARK: - Employee Identification API Response

public struct EmployeeIdentificationResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: EmployeeIdentificationData?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: EmployeeIdentificationData? = nil
    ) {
        self.success = success
        self.message = message
        self.code = code
        self.data = data
    }

    public var isBusinessSuccess: Bool {
        if success == false {
            return false
        }
        if let code = code, !(200...299).contains(code) {
            return false
        }
        return true
    }

    public var resolvedMessage: String? {
        let trimmed = message?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed?.isEmpty == false) ? trimmed : nil
    }
}

// MARK: - Employee Identification Data

public struct EmployeeIdentificationData: Codable, Equatable {
    public let empCode: String?
    public let empname: String?
    public let fatherName: String?
    public let empStatus: String?

    public let empPhotoName: String?
    public let empPhotoUrl: String?

    public let panCardName: String?
    public let panCardUrl: String?

    public let aadharCardName: String?
    public let aadharCardUrl: String?

    public let highestQualificationDescription: String?
    public let highestQualificationName: String?
    public let highestQualificationUrl: String?

    public let residentialProofDescription: String?
    public let residentialProofName: String?
    public let residentialProofUrl: String?

    public let appointmentLetterName: String?
    public let appointmentLetterUrl: String?

    public let passBookName: String?
    public let passBookUrl: String?

    public let handImpressionName: String?
    public let handImpressionUrl: String?

    public let panCardNo: String?
    public let empIDName: String?
    public let empEduName: String?
    public let empResiName: String?
    public let empEduDoc: String?
    public let empResiDoc: String?
    public let appointLetter: String?
    public let passBookDoc: String?
    public let handImpressionDoc: String?
}
