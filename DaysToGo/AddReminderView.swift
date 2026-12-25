//
//  AddReminderView.swift
//  DaysToGo
//

import SwiftUI
import DaysToGoKit

struct AddReminderView: View {
    /// The end date to save: nil unless it's really more than one day.
    static func resolvedEndDate(isMultiDay: Bool, start: Date, end: Date) -> Date? {
        guard isMultiDay, Calendar.current.startOfDay(for: end) > Calendar.current.startOfDay(for: start) else { return nil }
        return end
    }

    @Environment(\.dismiss) var dismiss

    @State private var title: String = ""
    @State private var date: Date = Date()
    @State private var isMultiDay: Bool = false
    @State private var endDate: Date = Date()
    @State private var description: String = ""
    @State private var selectedColor: PastelColor = .pastelGray
    @State private var notificationsEnabled: Bool = false
    @State private var notifyDaysBefore: [Int] = [0]
    @State private var repeatsAnnually: Bool = false

    var onSave: (Reminder) -> Void

    var body: some View {
        NavigationStack {
            ReminderFormView(
                title: $title,
                date: $date,
                isMultiDay: $isMultiDay,
                endDate: $endDate,
                description: $description,
                selectedColor: $selectedColor,
                notificationsEnabled: $notificationsEnabled,
                notifyDaysBefore: $notifyDaysBefore,
                repeatsAnnually: $repeatsAnnually
            )
            .navigationTitle("New Reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let newReminder = Reminder(
                            id: UUID(),
                            title: title,
                            date: date,
                            endDate: Self.resolvedEndDate(isMultiDay: isMultiDay, start: date, end: endDate),
                            description: description,
                            backgroundColor: selectedColor.rawValue,
                            notificationsEnabled: notificationsEnabled,
                            notifyDaysBefore: notifyDaysBefore,
                            repeatsAnnually: repeatsAnnually
                        )
                        onSave(newReminder)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                    .accessibilityLabel("Save new reminder")
                }

                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .accessibilityLabel("Cancel adding reminder")
                }
            }
        }
    }
}
