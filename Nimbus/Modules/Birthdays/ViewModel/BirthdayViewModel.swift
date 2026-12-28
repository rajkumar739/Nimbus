//
//  BirthdayViewModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 01/12/26.
//

import Foundation
import UIKit

// MARK: - Protocol Definition

public protocol BirthdayViewModelProtocol: AnyObject {
    var screenTitle: String { get }
    var eventTypes: [EmployeeEventType] { get }
    var selectedEventType: EmployeeEventType { get }
    var emptyStateMessage: String { get }
    var loadingMessage: String { get }
    var isLoading: Bool { get }
    var isListEmpty: Bool { get }

    var onLoadingChanged: ((Bool) -> Void)? { get set }
    var onDataUpdated: (() -> Void)? { get set }
    var onWishSent: ((BirthdayPerson) -> Void)? { get set }
    var onErrorOccurred: ((String, String) -> Void)? { get set }

    func loadBirthdays()
    func fetchBirthdays(unitCode: Int)
    func selectEventType(_ eventType: EmployeeEventType)
    func fetchEvents(unitCode: Int, eventType: EmployeeEventType)
    func numberOfSections() -> Int
    func numberOfRows(in section: Int) -> Int
    func sectionTitle(at section: Int) -> String
    func person(at indexPath: IndexPath) -> BirthdayPerson?
    func sendWish(at indexPath: IndexPath)
}

// MARK: - Concrete Implementation

public final class BirthdayViewModel: BirthdayViewModelProtocol {

    // MARK: - Constants

    public enum Constants {
        public static let defaultUnitCode = 0
        public static let todaySectionTitle = "Today"
        public static let upcomingSectionTitle = "Upcoming"
        public static let fetchBirthdaysErrorTitle = "Unable to Fetch Birthdays"
    }

    // MARK: - Date Formatters

    private static let inputDateFormatters: [DateFormatter] = {
        let formats = [
            "dd-MM-yyyy",
            "d-M-yyyy",
            "yyyy-MM-dd",
            "dd/MM/yyyy",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ss.SSS"
        ]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = format
            return formatter
        }
    }()

    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "d MMM"
        return formatter
    }()

    // MARK: - Dependencies

    private let employeeEventsService: EmployeeEventsServiceProtocol

    // MARK: - Public Properties

    public let screenTitle: String = "Birthdays"
    public let eventTypes: [EmployeeEventType] = EmployeeEventType.allCases
    public private(set) var selectedEventType: EmployeeEventType = .birthday

    public var emptyStateMessage: String {
        switch selectedEventType {
        case .birthday:
            return "No birthdays found."
        case .wedding:
            return "No wedding events found."
        case .workAnniversary:
            return "No work anniversary events found."
        case .newMember:
            return "No new-member events found."
        }
    }

    public var loadingMessage: String {
        return "Loading \(selectedEventType.rawValue.lowercased())..."
    }

    public private(set) var isLoading: Bool = false {
        didSet {
            onLoadingChanged?(isLoading)
        }
    }

    public var isListEmpty: Bool {
        return sections.isEmpty
    }

    // MARK: - Bindings

    public var onLoadingChanged: ((Bool) -> Void)?
    public var onDataUpdated: (() -> Void)?
    public var onWishSent: ((BirthdayPerson) -> Void)?
    public var onErrorOccurred: ((String, String) -> Void)?

    // MARK: - Private State

    private var sections: [BirthdaySection] = [] {
        didSet {
            onDataUpdated?()
        }
    }

    private var requestToken: Int = 0

    // MARK: - Initialization

    public init(employeeEventsService: EmployeeEventsServiceProtocol = EmployeeEventsService()) {
        self.employeeEventsService = employeeEventsService
    }

    // MARK: - Data Loading

    public func loadBirthdays() {
        fetchEvents(unitCode: Constants.defaultUnitCode, eventType: selectedEventType)
    }

    public func fetchBirthdays(unitCode: Int = Constants.defaultUnitCode) {
        fetchEvents(unitCode: unitCode, eventType: .birthday)
    }

    public func selectEventType(_ eventType: EmployeeEventType) {
        selectedEventType = eventType
        fetchEvents(unitCode: Constants.defaultUnitCode, eventType: eventType)
    }

    public func fetchEvents(unitCode: Int = Constants.defaultUnitCode, eventType: EmployeeEventType) {
        selectedEventType = eventType
        requestToken += 1
        let activeToken = requestToken

        isLoading = true
        employeeEventsService.fetchEmployeeEvents(
            unitCode: unitCode,
            eventType: eventType.rawValue
        ) { [weak self] result in
            guard let self = self else { return }
            guard activeToken == self.requestToken else { return }

            self.isLoading = false

            switch result {
            case .success(let response):
                self.handleEventsResponse(response)

            case .failure(let error):
                self.sections = []
                guard !error.isAuthenticationFailure else { return }
                self.onErrorOccurred?(
                    "Unable to Fetch \(eventType.rawValue)",
                    error.localizedDescription
                )
            }
        }
    }

    // MARK: - Table Helpers

    public func numberOfSections() -> Int {
        return sections.count
    }

    public func numberOfRows(in section: Int) -> Int {
        guard section >= 0, section < sections.count else { return 0 }
        return sections[section].items.count
    }

    public func sectionTitle(at section: Int) -> String {
        guard section >= 0, section < sections.count else { return "" }
        return sections[section].title
    }

    public func person(at indexPath: IndexPath) -> BirthdayPerson? {
        guard indexPath.section >= 0, indexPath.section < sections.count else { return nil }
        let items = sections[indexPath.section].items
        guard indexPath.row >= 0, indexPath.row < items.count else { return nil }
        return items[indexPath.row]
    }

    public func sendWish(at indexPath: IndexPath) {
        guard indexPath.section >= 0, indexPath.section < sections.count,
              indexPath.row >= 0, indexPath.row < sections[indexPath.section].items.count else { return }
        sections[indexPath.section].items[indexPath.row].hasSentWish = true
        let updatedPerson = sections[indexPath.section].items[indexPath.row]
        onWishSent?(updatedPerson)
    }

    // MARK: - Private Helpers

    private func handleEventsResponse(_ response: EmployeeEventsResponse) {
        guard response.isBusinessSuccess else {
            sections = []
            let message = response.resolvedMessage ?? AppConstants.Strings.generalError
            onErrorOccurred?("Unable to Fetch \(selectedEventType.rawValue)", message)
            return
        }

        let records = response.data ?? []
        var sectionOrder: [String] = []
        var grouped: [String: [BirthdayPerson]] = [:]
        let tones = BirthdayAvatarTone.allCases

        for (index, record) in records.enumerated() {
            guard let person = mapPerson(from: record, tone: tones[index % tones.count], index: index) else {
                continue
            }

            let title = resolveSectionTitle(for: record)
            if grouped[title] == nil {
                sectionOrder.append(title)
                grouped[title] = []
            }
            grouped[title]?.append(person)
        }

        sections = sectionOrder.map { title in
            BirthdaySection(title: title, items: grouped[title] ?? [])
        }
    }

    private func resolveSectionTitle(for record: EmployeeEventRecord) -> String {
        let trimmedSeq = record.seq?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmedSeq.isEmpty {
            return trimmedSeq
        }
        return (record.daysRemaining == 0) ? Constants.todaySectionTitle : Constants.upcomingSectionTitle
    }

    private func mapPerson(
        from record: EmployeeEventRecord,
        tone: BirthdayAvatarTone,
        index: Int
    ) -> BirthdayPerson? {
        let trimmedEmpName = record.empname?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedEmpCode = record.empCode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let displayName = Self.extractEmployeeName(from: trimmedEmpName, empCode: trimmedEmpCode)
        guard !displayName.isEmpty else { return nil }

        let formattedDate = Self.formatBirthdayDate(
            dateString: record.date,
            eventDateString: record.eventDate
        )
        let trimmedDesignation = record.designation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedDayName = record.dayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedImage = record.image?.trimmingCharacters(in: .whitespacesAndNewlines)
        let imageURL = (trimmedImage?.isEmpty == false) ? trimmedImage : nil

        let sectionTitle = resolveSectionTitle(for: record)
        let isToday = sectionTitle.caseInsensitiveCompare(Constants.todaySectionTitle) == .orderedSame
            || record.daysRemaining == 0

        let identifier = !trimmedEmpCode.isEmpty ? trimmedEmpCode : "\(displayName)-\(formattedDate)-\(index)"

        return BirthdayPerson(
            id: identifier,
            empCode: trimmedEmpCode,
            name: displayName,
            initials: Self.extractInitials(from: displayName),
            designation: trimmedDesignation,
            subtitle: trimmedDayName,
            dateText: formattedDate,
            imageURL: imageURL,
            isToday: isToday,
            avatarTone: tone,
            hasSentWish: false,
            contact: record.contact?.trimmingCharacters(in: .whitespacesAndNewlines),
            emailID: record.emailID?.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private static func extractEmployeeName(from rawEmpName: String, empCode: String) -> String {
        guard !rawEmpName.isEmpty else { return empCode }

        if let dashIndex = rawEmpName.firstIndex(of: "-") {
            let prefix = String(rawEmpName[..<dashIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
            let suffix = String(rawEmpName[rawEmpName.index(after: dashIndex)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesEmpCode = !empCode.isEmpty && prefix.caseInsensitiveCompare(empCode) == .orderedSame
            let isNumericPrefix = !prefix.isEmpty && prefix.allSatisfy(\.isNumber)
            if (matchesEmpCode || isNumericPrefix), !suffix.isEmpty {
                return suffix
            }
        }

        return rawEmpName
    }

    private static func formatBirthdayDate(dateString: String?, eventDateString: String?) -> String {
        let trimmedDate = dateString?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if let parsed = parseDate(trimmedDate) ?? parseDate(eventDateString) {
            return displayDateFormatter.string(from: parsed)
        }
        return trimmedDate
    }

    private static func parseDate(_ rawValue: String?) -> Date? {
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }

        for formatter in inputDateFormatters {
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = isoFormatter.date(from: trimmed) {
            return date
        }

        isoFormatter.formatOptions = [.withInternetDateTime]
        return isoFormatter.date(from: trimmed)
    }

    private static func extractInitials(from name: String) -> String {
        let words = name
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }

        let initials = words.prefix(2).compactMap { $0.first.map { String($0).uppercased() } }.joined()
        return initials.isEmpty ? "?" : initials
    }
}
