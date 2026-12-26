import WidgetKit
import SwiftUI
import AppIntents
import DaysToGoKit
import os

struct IntentProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), reminder: .placeholder)
    }

    func snapshot(for configuration: SelectReminderIntent, in context: Context) async -> SimpleEntry {
        SimpleEntry(date: Date(), reminder: .placeholder)
    }

    func timeline(for configuration: SelectReminderIntent, in context: Context) async -> Timeline<SimpleEntry> {
        let reminder = fetchReminder(for: configuration)
        let entry = SimpleEntry(date: Date(), reminder: reminder)
        // Refresh just after midnight so the day count changes with the date.
        let calendar = Calendar.current
        let nextMidnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date()))
            .map { $0.addingTimeInterval(60) } ?? Date().addingTimeInterval(3600)
        return Timeline(entries: [entry], policy: .after(nextMidnight))
    }

    private func fetchReminder(for configuration: SelectReminderIntent) -> Reminder? {
        guard let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppConstants.appGroupID) else {
            return nil
        }
        let fileURL = dir.appendingPathComponent(AppConstants.remindersFileName)

        if let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
           let modDate = attributes[.modificationDate] as? Date {
            let hours = Date().timeIntervalSince(modDate) / 3600
            if hours > 1 {
                os_log(.info, log: OSLog.default, "Widget data is %d hours old", Int(hours))
            }
        }

        guard let data = try? Data(contentsOf: fileURL),
              let all = try? JSONDecoder().decode([Reminder].self, from: data) else {
            return nil
        }

        let upcoming = all.filter { !$0.isPast }.sorted { $0.date < $1.date }

        // Use the pinned reminder if it is still upcoming; otherwise fall back.
        if let pinnedID = configuration.reminder?.id,
           let pinned = upcoming.first(where: { $0.id.uuidString == pinnedID }) {
            return pinned
        }

        return upcoming.first
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let reminder: Reminder?
}

struct DaysToGoWidgetEntryView: View {
    var entry: IntentProvider.Entry

    var body: some View {
        VStack {
            if let reminder = entry.reminder {
                Text(reminder.title)
                    .font(.headline)
                    .foregroundColor(.black)
                    .padding(.top)

                Spacer()

                if let day = reminder.currentDayNumber {
                    Text("Day \(day)")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.black)
                    Text("of \(reminder.dayCount)")
                        .font(.headline)
                        .foregroundColor(.black)
                } else if reminder.daysRemaining == 0 {
                    Text("Today")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.black)
                } else {
                    Text("\(reminder.daysRemaining)")
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.5)
                        .foregroundColor(.black)
                    Text(reminder.daysRemaining == 1 ? "day to go" : "days to go")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.black.opacity(0.7))
                }

                Spacer()
            } else {
                Text("No Upcoming Reminders")
                    .font(.headline)
                    .foregroundColor(.black)
            }
        }
        .containerBackground(for: .widget) {
            // Same soft gradient as the tiles in the app.
            let tint = colorFromString(entry.reminder?.backgroundColor) ?? Color.gray
            ZStack {
                LinearGradient(colors: [tint, tint.opacity(0.65)], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [.white.opacity(0.45), .clear], center: .topLeading, startRadius: 0, endRadius: 200)
            }
        }
    }
}

@main
struct DaysToGoWidget: Widget {
    let kind: String = AppConstants.widgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectReminderIntent.self, provider: IntentProvider()) { entry in
            DaysToGoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Days To Go")
        .description("See your upcoming reminders.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

extension Reminder {
    static var placeholder: Reminder {
        Reminder(title: "An Event", date: Date().addingTimeInterval(86400 * 5))
    }
}
