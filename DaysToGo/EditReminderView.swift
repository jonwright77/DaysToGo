//
//  EditReminderView.swift
//  DaysToGo
//

import SwiftUI
import DaysToGoKit

struct EditReminderView: View {
    @Environment(\.dismiss) var dismiss

    @Binding var reminder: Reminder
    @State private var updatedTitle: String
    @State private var updatedDate: Date
    @State private var updatedIsMultiDay: Bool
    @State private var updatedEndDate: Date
    @State private var updatedDescription: String
    @State private var updatedSelectedColor: PastelColor
    @State private var updatedNotificationsEnabled: Bool
    @State private var updatedNotifyDaysBefore: [Int]
    @State private var updatedRepeatsAnnually: Bool

    var onSave: (Reminder) -> Void

    init(reminder: Binding<Reminder>, onSave: @escaping (Reminder) -> Void) {
        self._reminder = reminder
        self._updatedTitle = State(initialValue: reminder.wrappedValue.title)
        self._updatedDate = State(initialValue: reminder.wrappedValue.date)
        self._updatedIsMultiDay = State(initialValue: reminder.wrappedValue.isMultiDay)
        self._updatedEndDate = State(initialValue: reminder.wrappedValue.endDate ?? reminder.wrappedValue.date)
        self._updatedDescription = State(initialValue: reminder.wrappedValue.description ?? "")
        self._updatedSelectedColor = State(initialValue: PastelColor(rawValue: reminder.wrappedValue.backgroundColor ?? "Pastel Gray") ?? .pastelGray)
        self._updatedNotificationsEnabled = State(initialValue: reminder.wrappedValue.notificationsEnabled)
        self._updatedNotifyDaysBefore = State(initialValue: reminder.wrappedValue.notifyDaysBefore.isEmpty ? [0] : reminder.wrappedValue.notifyDaysBefore)
        self._updatedRepeatsAnnually = State(initialValue: reminder.wrappedValue.repeatsAnnually)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            ReminderFormView(
                title: $updatedTitle,
                date: $updatedDate,
                isMultiDay: $updatedIsMultiDay,
                endDate: $updatedEndDate,
                description: $updatedDescription,
                selectedColor: $updatedSelectedColor,
                notificationsEnabled: $updatedNotificationsEnabled,
                notifyDaysBefore: $updatedNotifyDaysBefore,
                repeatsAnnually: $updatedRepeatsAnnually
            )
            .navigationTitle("Edit Reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        reminder.title = updatedTitle
                        reminder.date = updatedDate
                        reminder.endDate = AddReminderView.resolvedEndDate(isMultiDay: updatedIsMultiDay, start: updatedDate, end: updatedEndDate)
                        reminder.description = updatedDescription
                        reminder.backgroundColor = updatedSelectedColor.rawValue
                        reminder.notificationsEnabled = updatedNotificationsEnabled
                        reminder.notifyDaysBefore = updatedNotifyDaysBefore
                        reminder.repeatsAnnually = updatedRepeatsAnnually
                        onSave(reminder)
                        dismiss()
                    }
                    .accessibilityLabel("Save changes to reminder")
                }

                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .accessibilityLabel("Cancel editing reminder")
                }
            }
        }
    }
}
