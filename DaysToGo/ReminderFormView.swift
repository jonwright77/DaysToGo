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
    @Binding var isMultiDay: Bool
    @Binding var endDate: Date
    @Binding var description: String
    @Binding var selectedColor: PastelColor
    @Binding var notificationsEnabled: Bool
    @Binding var notifyDaysBefore: [Int]
    @Binding var repeatsAnnually: Bool

    @State private var notificationsDenied = false

    var body: some View {
        Form {
            Section(header: Text("Title")) {
                TextField("Enter reminder title", text: $title)
            }

            Section {
                Toggle("Multiple days", isOn: $isMultiDay.animation())
                DatePicker(isMultiDay ? "Start date" : "Select date", selection: $date, displayedComponents: .date)
                if isMultiDay {
                    DatePicker("End date", selection: $endDate, in: date..., displayedComponents: .date)
                }
            } header: {
                Text("Date")
            } footer: {
                if isMultiDay {
                    let days = (Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: date), to: Calendar.current.startOfDay(for: endDate)).day ?? 0) + 1
                    Text("\(max(days, 1)) days. The countdown is to the first day; afterwards History lets you flip through every day.")
                }
            }
            .onChange(of: date) { _, newDate in
                if endDate < newDate { endDate = newDate }
            }
            .onChange(of: isMultiDay) { _, multi in
                if multi && Calendar.current.startOfDay(for: endDate) <= Calendar.current.startOfDay(for: date) {
                    endDate = Calendar.current.date(byAdding: .day, value: 6, to: date) ?? date
                }
            }

            Section(header: Text("Details")) {
                TextEditor(text: $description)
                    .frame(height: 100)
            }

            Section(header: Text("Colour")) {
                ColorPickerView(selectedColor: $selectedColor)
            }

            Section {
                Toggle("Notify me", isOn: $notificationsEnabled)
                    .onChange(of: notificationsEnabled) { _, enabled in
                        guard enabled else { return }
                        Task {
                            let allowed = await NotificationService.requestPermission()
                            notificationsDenied = !allowed
                            if !allowed { notificationsEnabled = false }
                        }
                    }
                if notificationsDenied {
                    Button("Notifications are turned off for Days To Go. Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(.footnote)
                }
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
            } header: {
                Text("Notifications")
            }

            Section(header: Text("Repeat")) {
                Toggle("Repeat annually", isOn: $repeatsAnnually)
            }
        }
    }
}
