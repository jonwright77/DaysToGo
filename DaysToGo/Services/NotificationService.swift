//
//  NotificationService.swift
//  DaysToGo
//

import UserNotifications
import DaysToGoKit

struct NotificationService {

    // Lead-time options shown in the form UI (days before the event).
    static let availableLeadTimes: [(days: Int, label: String)] = [
        (0, "Day of event"),
        (1, "1 day before"),
        (3, "3 days before"),
        (7, "7 days before")
    ]

    /// Asks for permission to show alerts, if it hasn't been decided yet.
    /// Returns true when notifications are allowed.
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        default:
            return (try? await center.requestAuthorization(options: [.alert, .badge, .sound])) ?? false
        }
    }

    /// Schedules all pending notifications for a reminder.
    /// Cancels any existing notifications first to avoid duplicates.
    static func schedule(for reminder: Reminder) {
        // Always clear old ones first, so turning notifications off (here or on
        // another device) removes them.
        cancel(for: reminder)
        guard reminder.notificationsEnabled else { return }

        let center = UNUserNotificationCenter.current()
        let calendar = Calendar.current
        let leadTimes = reminder.notifyDaysBefore.isEmpty ? [0] : reminder.notifyDaysBefore

        for daysBefore in leadTimes {
            guard let triggerDay = calendar.date(byAdding: .day, value: -daysBefore, to: reminder.date) else { continue }

            var components = calendar.dateComponents([.year, .month, .day], from: triggerDay)
            components.hour = 9
            components.minute = 0
            // Compare the actual 9am delivery time, so a "day of" reminder saved
            // that morning still notifies.
            guard let fireDate = calendar.date(from: components), fireDate > Date() else { continue }

            let content = UNMutableNotificationContent()
            if daysBefore == 0 {
                content.title = "Today: \(reminder.title)"
                content.body = "Your countdown day has arrived!"
            } else {
                let unit = daysBefore == 1 ? "day" : "days"
                content.title = "\(reminder.title) in \(daysBefore) \(unit)"
                content.body = "Your countdown is coming up soon."
            }
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: "\(reminder.id.uuidString)-\(daysBefore)",
                content: content,
                trigger: trigger
            )
            center.add(request) { error in
                if let error {
                    AppLogger.general.error("Failed to schedule notification: \(error.localizedDescription)")
                }
            }
        }
    }

    /// Cancels all pending notifications for a reminder across all possible lead times.
    static func cancel(for reminder: Reminder) {
        let identifiers = availableLeadTimes.map { "\(reminder.id.uuidString)-\($0.days)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
