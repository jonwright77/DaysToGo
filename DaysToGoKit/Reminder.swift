//
//  Reminder.swift
//  DaysToGoKit
//
//  Created by Gemini on 02/11/2025.
//

import Foundation
import CloudKit
import Combine

// MARK: - Reminder Model

public struct Reminder: Identifiable, Hashable, Codable {

    enum RecordType: String { case reminder = "Reminder" }
    public static let recordType = RecordType.reminder.rawValue

    public let id: UUID
    public var recordID: CKRecord.ID?
    public var title: String
    public var date: Date
    /// Last day of a multi-day reminder (e.g. a holiday). `nil` for a single day.
    public var endDate: Date?
    public var description: String?
    public var backgroundColor: String?
    public var modifiedAt: Date
    public var notificationsEnabled: Bool
    public var notifyDaysBefore: [Int]
    public var repeatsAnnually: Bool

    public init(id: UUID = UUID(), recordID: CKRecord.ID? = nil, title: String, date: Date, endDate: Date? = nil, description: String? = nil, backgroundColor: String? = nil, modifiedAt: Date = Date(), notificationsEnabled: Bool = false, notifyDaysBefore: [Int] = [], repeatsAnnually: Bool = false) {
        self.id = id
        self.recordID = recordID
        self.title = title
        self.date = date
        self.endDate = endDate
        self.description = description
        self.backgroundColor = backgroundColor
        self.modifiedAt = modifiedAt
        self.notificationsEnabled = notificationsEnabled
        self.notifyDaysBefore = notifyDaysBefore
        self.repeatsAnnually = repeatsAnnually
    }
    
    public var daysRemaining: Int {
        let start = Calendar.current.startOfDay(for: Date())
        let end = Calendar.current.startOfDay(for: date)
        return Calendar.current.dateComponents([.day], from: start, to: end).day ?? 0
    }
    
    enum CodingKeys: String, CodingKey {
        case id, title, date, endDate, description, backgroundColor, modifiedAt
        case notificationsEnabled, notifyDaysBefore, repeatsAnnually
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        date = try container.decode(Date.self, forKey: .date)
        endDate = try container.decodeIfPresent(Date.self, forKey: .endDate)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        backgroundColor = try container.decodeIfPresent(String.self, forKey: .backgroundColor)
        modifiedAt = try container.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? Date()
        notificationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? false
        notifyDaysBefore = try container.decodeIfPresent([Int].self, forKey: .notifyDaysBefore) ?? []
        repeatsAnnually = try container.decodeIfPresent(Bool.self, forKey: .repeatsAnnually) ?? false
        recordID = nil // recordID is not saved locally
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(date, forKey: .date)
        try container.encodeIfPresent(endDate, forKey: .endDate)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encodeIfPresent(backgroundColor, forKey: .backgroundColor)
        try container.encode(modifiedAt, forKey: .modifiedAt)
        try container.encode(notificationsEnabled, forKey: .notificationsEnabled)
        try container.encode(notifyDaysBefore, forKey: .notifyDaysBefore)
        try container.encode(repeatsAnnually, forKey: .repeatsAnnually)
    }
    
    public init?(from record: CKRecord) {
        guard let title = record["title"] as? String,
              let date = record["date"] as? Date else {
            return nil
        }

        self.init(id: UUID(uuidString: record.recordID.recordName) ?? UUID(),
                  recordID: record.recordID,
                  title: title,
                  date: date,
                  endDate: record["endDate"] as? Date,
                  description: record["description"] as? String,
                  backgroundColor: record["backgroundColor"] as? String,
                  modifiedAt: record["modifiedAt"] as? Date ?? Date(),
                  notificationsEnabled: (record["notificationsEnabled"] as? NSNumber)?.boolValue ?? false,
                  notifyDaysBefore: (record["notifyDaysBefore"] as? [NSNumber])?.map { $0.intValue } ?? [],
                  repeatsAnnually: (record["repeatsAnnually"] as? NSNumber)?.boolValue ?? false)
    }

    public var record: CKRecord {
        let record: CKRecord
        if let recordID = recordID {
            record = CKRecord(recordType: Self.recordType, recordID: recordID)
        } else {
            record = CKRecord(recordType: Self.recordType, recordID: CKRecord.ID(recordName: id.uuidString, zoneID: .default))
        }
        record["title"] = title
        record["date"] = date
        record["endDate"] = endDate
        record["description"] = description
        record["backgroundColor"] = backgroundColor
        record["modifiedAt"] = modifiedAt
        record["notificationsEnabled"] = NSNumber(booleanLiteral: notificationsEnabled)
        record["notifyDaysBefore"] = notifyDaysBefore.map { NSNumber(value: $0) } as [NSNumber]
        record["repeatsAnnually"] = NSNumber(booleanLiteral: repeatsAnnually)
        return record
    }
}

extension Reminder {
    public var reflectionDate: Date? {
        let days = daysRemaining
        let today = Calendar.current.startOfDay(for: Date())
        return Calendar.current.date(byAdding: .day, value: -days, to: today)
    }
}

// MARK: - Multi-day reminders

extension Reminder {
    private static var calendar: Calendar { Calendar.current }

    /// Start of the first day.
    public var startDay: Date { Self.calendar.startOfDay(for: date) }

    /// Start of the last day (the same as `startDay` for single-day reminders).
    public var endDay: Date {
        guard let endDate else { return startDay }
        return max(startDay, Self.calendar.startOfDay(for: endDate))
    }

    /// True when the reminder covers more than one day.
    public var isMultiDay: Bool { endDay > startDay }

    /// Number of days covered (1 for a single day).
    public var dayCount: Int {
        (Self.calendar.dateComponents([.day], from: startDay, to: endDay).day ?? 0) + 1
    }

    /// Every day covered, in order.
    public var days: [Date] {
        (0..<dayCount).compactMap { Self.calendar.date(byAdding: .day, value: $0, to: startDay) }
    }

    /// Days from today until the last day (negative once it has finished).
    public var daysUntilEnd: Int {
        let today = Self.calendar.startOfDay(for: Date())
        return Self.calendar.dateComponents([.day], from: today, to: endDay).day ?? 0
    }

    /// The reminder has finished: it belongs in History.
    public var isPast: Bool { daysUntilEnd < 0 }

    /// A multi-day reminder that has started but not finished.
    public var isInProgress: Bool { isMultiDay && daysRemaining <= 0 && daysUntilEnd >= 0 }

    /// 1-based index of today within a reminder that is in progress.
    public var currentDayNumber: Int? {
        guard isInProgress else { return nil }
        return -daysRemaining + 1
    }

    /// Days that have happened so far (all of them once it's finished, none before it starts).
    public var elapsedDays: [Date] {
        let today = Self.calendar.startOfDay(for: Date())
        return days.filter { $0 <= today }
    }

    /// "12 – 19 August 2026", "28 August – 3 September 2026" or a single date.
    public var dateRangeText: String {
        let full = Date.FormatStyle.dateTime.day().month(.wide).year()
        guard isMultiDay else { return date.formatted(full.weekday(.wide)) }
        let sameYear = Self.calendar.component(.year, from: startDay) == Self.calendar.component(.year, from: endDay)
        let sameMonth = sameYear && Self.calendar.component(.month, from: startDay) == Self.calendar.component(.month, from: endDay)
        let startText: String
        if sameMonth {
            startText = startDay.formatted(.dateTime.day())
        } else if sameYear {
            startText = startDay.formatted(.dateTime.day().month(.wide))
        } else {
            startText = startDay.formatted(full)
        }
        return "\(startText) – \(endDay.formatted(full))"
    }

    /// The same reminder moved by whole years, keeping its length.
    public func shifted(byYears years: Int) -> (date: Date, endDate: Date?)? {
        guard let newDate = Self.calendar.date(byAdding: .year, value: years, to: date) else { return nil }
        let newEnd = endDate.flatMap { Self.calendar.date(byAdding: .year, value: years, to: $0) }
        return (newDate, newEnd)
    }
}
