//
//  ReminderFormView.swift
//  DaysToGo
//

import SwiftUI
import DaysToGoKit

/// Reusable form component for reminder fields.
struct ReminderFormView: View {
    @Binding var title: String
    @Binding var date: Date
    @Binding var description: String
    @Binding var selectedColor: PastelColor
    @Binding var notificationsEnabled: Bool
    @Binding var notifyDaysBefore: [Int]
    @Binding var repeatsAnnually: Bool

    var body: some View {
        Form {
            Section(header: Text("Title")) {
                TextField("Enter reminder title", text: $title)
            }

            Section(header: Text("Date")) {
                DatePicker("Select date", selection: $date, displayedComponents: .date)
            }

            Section(header: Text("Details")) {
                TextEditor(text: $description)
                    .frame(height: 100)
            }

            Section(header: Text("Colour")) {
                ColorPickerView(selectedColor: $selectedColor)
            }

            Section(header: Text("Notifications")) {
                Toggle("Notify me", isOn: $notificationsEnabled)
                if notificationsEnabled {
                    ForEach(NotificationService.availableLeadTimes, id: \.days) { option in
                        Button {
                            if notifyDaysBefore.contains(option.days) {
                                notifyDaysBefore = notifyDaysBefore.filter { $0 != option.days }
                            } else {
                                notifyDaysBefore.append(option.days)
                            }
                        } label: {
                            HStack {
                                Image(systemName: notifyDaysBefore.contains(option.days) ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(notifyDaysBefore.contains(option.days) ? .accentColor : .secondary)
                                Text(option.label)
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                }
            }

            Section(header: Text("Repeat")) {
                Toggle("Repeat annually", isOn: $repeatsAnnually)
            }
        }
    }
}
