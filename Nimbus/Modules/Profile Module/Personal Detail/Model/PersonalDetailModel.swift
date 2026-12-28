//
//  PersonalDetailModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 23/12/26.
//

import Foundation

// MARK: - Employee Job Profile API Response

public struct EmployeeJobProfileResponse: Codable, Equatable {
    public let success: Bool?
    public let message: String?
    public let code: Int?
    public let data: EmployeeJobProfileData?

    public init(
        success: Bool? = nil,
        message: String? = nil,
        code: Int? = nil,
        data: EmployeeJobProfileData? = nil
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

// MARK: - Employee Job Profile Data (Used Parameters Only)

public struct EmployeeJobProfileData: Codable, Equatable {
    // Profile Header & Personal Details
    public let empCode: String?
    public let empName: String?
    public let salutation: String?
    public let gender: String?
    public let designationName: String?
    public let jobType: String?
    public let fatherName: String?
    public let motherName: String?
    public let dob: String?
    public let marriedStatus: String?
    public let spouseName: String?
    public let dom: String?
    public let empStatus: String?
    public let aadhaarCardNo: String?
    public let uanNumber: String?
    public let panNo: String?
    public let emailID: String?
    public let imgUrlPhoto: String?

    // Professional Details
    public let clientName: String?
    public let unitName: String?
    public let branchName: String?
    public let zonalOffice: String?
    public let categoryName: String?
    public let deptName: String?
    public let empCatCode: String?
    public let gLevelName: String?
    public let pfMemDate: String?
    public let zoneCode: Int?
    public let esiMemDate: String?
    public let pfNo: String?
    public let esiNo: String?

    public init(
        empCode: String? = nil,
        empName: String? = nil,
        salutation: String? = nil,
        gender: String? = nil,
        designationName: String? = nil,
        jobType: String? = nil,
        fatherName: String? = nil,
        motherName: String? = nil,
        dob: String? = nil,
        marriedStatus: String? = nil,
        spouseName: String? = nil,
        dom: String? = nil,
        empStatus: String? = nil,
        aadhaarCardNo: String? = nil,
        uanNumber: String? = nil,
        panNo: String? = nil,
        emailID: String? = nil,
        imgUrlPhoto: String? = nil,
        clientName: String? = nil,
        unitName: String? = nil,
        branchName: String? = nil,
        zonalOffice: String? = nil,
        categoryName: String? = nil,
        deptName: String? = nil,
        empCatCode: String? = nil,
        gLevelName: String? = nil,
        pfMemDate: String? = nil,
        zoneCode: Int? = nil,
        esiMemDate: String? = nil,
        pfNo: String? = nil,
        esiNo: String? = nil
    ) {
        self.empCode = empCode
        self.empName = empName
        self.salutation = salutation
        self.gender = gender
        self.designationName = designationName
        self.jobType = jobType
        self.fatherName = fatherName
        self.motherName = motherName
        self.dob = dob
        self.marriedStatus = marriedStatus
        self.spouseName = spouseName
        self.dom = dom
        self.empStatus = empStatus
        self.aadhaarCardNo = aadhaarCardNo
        self.uanNumber = uanNumber
        self.panNo = panNo
        self.emailID = emailID
        self.imgUrlPhoto = imgUrlPhoto
        self.clientName = clientName
        self.unitName = unitName
        self.branchName = branchName
        self.zonalOffice = zonalOffice
        self.categoryName = categoryName
        self.deptName = deptName
        self.empCatCode = empCatCode
        self.gLevelName = gLevelName
        self.pfMemDate = pfMemDate
        self.zoneCode = zoneCode
        self.esiMemDate = esiMemDate
        self.pfNo = pfNo
        self.esiNo = esiNo
    }

    enum CodingKeys: String, CodingKey {
        case empCode = "EMPCODE"
        case empName = "EMPNAME"
        case salutation = "SALUTATION"
        case designationName = "DESINAME"
        case jobType = "JOBTYPE"
        case fatherName = "FATHERNAME"
        case motherName = "MOTHERNAME"
        case dob = "DOB"
        case marriedStatus = "MARRIEDSTATUS"
        case spouseName = "SPOUSENAME"
        case dom = "DOM"
        case empStatus = "EmpStatus"
        case aadhaarCardNo = "AADHARCARDNO"
        case uanNumber = "UANNUMBER"
        case panNo = "PANNO"
        case emailID = "EmailID"
        case imgUrlPhoto = "IMGURLPHOTO"
        case clientName = "CLIENTNAME"
        case unitName = "UNITNAME"
        case branchName = "BRANCHNAME"
        case zonalOffice = "ZonalOffice"
        case categoryName = "CATEGORYNAME"
        case deptName = "DEPTNAME"
        case empCatCode = "EMPCATCODE"
        case gLevelName = "GLEVELNAME"
        case pfMemDate = "PFMEMDATE"
        case zoneCode = "ZoneCode"
        case esiMemDate = "ESIMEMDATE"
        case pfNo = "PFNO"
        case esiNo = "ESINO"
    }

    private enum GenderCodingKeys: String, CodingKey {
        case GENDER, Gender, gender, SEX, Sex, sex
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let genderContainer = try decoder.container(keyedBy: GenderCodingKeys.self)
        empCode = container.decodeLossyString(forKey: .empCode)
        empName = try container.decodeIfPresent(String.self, forKey: .empName)
        salutation = try container.decodeIfPresent(String.self, forKey: .salutation)
        gender = genderContainer.decodeFirstPresentString(forKeys: [.GENDER, .Gender, .gender, .SEX, .Sex, .sex])
        designationName = try container.decodeIfPresent(String.self, forKey: .designationName)
        jobType = try container.decodeIfPresent(String.self, forKey: .jobType)
        fatherName = try container.decodeIfPresent(String.self, forKey: .fatherName)
        motherName = try container.decodeIfPresent(String.self, forKey: .motherName)
        dob = try container.decodeIfPresent(String.self, forKey: .dob)
        marriedStatus = try container.decodeIfPresent(String.self, forKey: .marriedStatus)
        spouseName = try container.decodeIfPresent(String.self, forKey: .spouseName)
        dom = try container.decodeIfPresent(String.self, forKey: .dom)
        empStatus = try container.decodeIfPresent(String.self, forKey: .empStatus)
        aadhaarCardNo = container.decodeLossyString(forKey: .aadhaarCardNo)
        uanNumber = container.decodeLossyString(forKey: .uanNumber)
        panNo = try container.decodeIfPresent(String.self, forKey: .panNo)
        emailID = try container.decodeIfPresent(String.self, forKey: .emailID)
        imgUrlPhoto = try container.decodeIfPresent(String.self, forKey: .imgUrlPhoto)

        clientName = try container.decodeIfPresent(String.self, forKey: .clientName)
        unitName = try container.decodeIfPresent(String.self, forKey: .unitName)
        branchName = try container.decodeIfPresent(String.self, forKey: .branchName)
        zonalOffice = try container.decodeIfPresent(String.self, forKey: .zonalOffice)
        categoryName = try container.decodeIfPresent(String.self, forKey: .categoryName)
        deptName = try container.decodeIfPresent(String.self, forKey: .deptName)
        empCatCode = try container.decodeIfPresent(String.self, forKey: .empCatCode)
        gLevelName = try container.decodeIfPresent(String.self, forKey: .gLevelName)
        pfMemDate = try container.decodeIfPresent(String.self, forKey: .pfMemDate)
        zoneCode = container.decodeLossyInt(forKey: .zoneCode)
        esiMemDate = try container.decodeIfPresent(String.self, forKey: .esiMemDate)
        pfNo = container.decodeLossyString(forKey: .pfNo)
        esiNo = container.decodeLossyString(forKey: .esiNo)
    }
}

// MARK: - UI Display Model

public struct PersonalDetailDisplayModel: Equatable {
    public let name: String
    public let designation: String
    public let jobType: String
    public let fatherName: String
    public let motherName: String
    public let dob: String
    public let maritalStatus: String
    public let spouseName: String
    public let dom: String
    public let employeeStatus: String
    public let aadhaarNumber: String
    public let mobile: String
    public let uanNumber: String
    public let panNumber: String
    public let email: String

    public init(
        name: String,
        designation: String,
        jobType: String,
        fatherName: String,
        motherName: String,
        dob: String,
        maritalStatus: String,
        spouseName: String,
        dom: String,
        employeeStatus: String,
        aadhaarNumber: String,
        mobile: String,
        uanNumber: String,
        panNumber: String,
        email: String
    ) {
        self.name = name
        self.designation = designation
        self.jobType = jobType
        self.fatherName = fatherName
        self.motherName = motherName
        self.dob = dob
        self.maritalStatus = maritalStatus
        self.spouseName = spouseName
        self.dom = dom
        self.employeeStatus = employeeStatus
        self.aadhaarNumber = aadhaarNumber
        self.mobile = mobile
        self.uanNumber = uanNumber
        self.panNumber = panNumber
        self.email = email
    }
}

private extension KeyedDecodingContainer {
    func decodeLossyInt(forKey key: Key) -> Int? {
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return intValue
        }
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            let trimmed = stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            return Int(trimmed)
        }
        return nil
    }

    func decodeLossyString(forKey key: Key) -> String? {
        if let stringValue = try? decodeIfPresent(String.self, forKey: key) {
            return stringValue
        }
        if let intValue = try? decodeIfPresent(Int.self, forKey: key) {
            return String(intValue)
        }
        if let doubleValue = try? decodeIfPresent(Double.self, forKey: key) {
            return String(doubleValue)
        }
        return nil
    }

    func decodeFirstPresentString(forKeys keys: [Key]) -> String? {
        for key in keys {
            if let value = decodeLossyString(forKey: key)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !value.isEmpty {
                return value
            }
        }
        return nil
    }
}
