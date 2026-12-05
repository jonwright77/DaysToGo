//
//  SelectReminderIntent.swift
//  DaysToGoWidget
//

import AppIntents
import DaysToGoKit

// MARK: - ReminderEntity

struct ReminderEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Reminder"
    static var defaultQuery = ReminderEntityQuery()

    let id: String
    let title: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: LocalizedStringResource(stringLiteral: title))
    }
}

// MARK: - ReminderEntityQuery

struct ReminderEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ReminderEntity] {
        loadUpcomingReminders()
            .filter { identifiers.contains($0.id.uuidString) }
            .map { ReminderEntity(id: $0.id.uuidString, title: $0.title) }
    }

    func suggestedEntities() async throws -> [ReminderEntity] {
        loadUpcomingReminders()
            .map { ReminderEntity(id: $0.id.uuidString, title: $0.title) }
    }

    private func loadUpcomingReminders() -> [Reminder] {
        guard let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppConstants.appGroupID),
              let data = try? Data(contentsOf: dir.appendingPathComponent(AppConstants.remindersFileName)),
              let all = try? JSONDecoder().decode([Reminder].self, from: data) else {
            return []
        }
        return all.filter { $0.daysRemaining >= 0 }.sorted { $0.date < $1.date }
    }
}

// MARK: - SelectReminderIntent

struct SelectReminderIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Select Reminder"
    static var description = IntentDescription("Pin a specific reminder to this widget.")

    @Parameter(title: "Reminder")
    var reminder: ReminderEntity?
}
