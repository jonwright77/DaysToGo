//
//  AddReminderView.swift
//  DaysToGo
//

import SwiftUI
import DaysToGoKit

struct AddReminderView: View {
    @Environment(\.dismiss) var dismiss

    @State private var title: String = ""
    @State private var date: Date = Date()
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
