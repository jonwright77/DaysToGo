//
//  ReminderListViewModel.swift
//  DaysToGo
//
//  Created by Jon Wright on 01/11/2025.
//

import Foundation
import Combine
import DaysToGoKit

@MainActor
class ReminderListViewModel: ObservableObject {
    @Published var reminders: [Reminder] = []
    @Published var lastRefreshDate: Date = Date()
    /// A reminder deleted from the list that can still be restored with Undo.
    @Published private(set) var pendingDeletion: Reminder?
    private var deletionTask: Task<Void, Never>?
    /// How long Undo is offered before the delete is made permanent.
    static let undoInterval: TimeInterval = 5

    /// One row of the timeline: a month label, the Today marker, or a reminder.
    enum TimelineEntry: Identifiable, Equatable {
        case month(Date)
        case today
        case past(Reminder)
        case upcoming(Reminder)

        static let todayID = "timeline-today"

        var id: String {
            switch self {
            case .month(let date): return "month-\(date.timeIntervalSince1970)"
            case .today: return Self.todayID
            case .past(let reminder), .upcoming(let reminder): return reminder.id.uuidString
            }
        }
    }

    private let reminderStore: any ReminderStoring
    private var cancellables = Set<AnyCancellable>()

    /// Reminders that haven't finished: upcoming, today, or multi-day ones in progress.
    var futureReminders: [Reminder] {
        visibleReminders.filter { !$0.isPast }.sorted { $0.date < $1.date }
    }

    /// Reminders whose last day has passed, most recent first.
    var pastReminders: [Reminder] {
        visibleReminders.filter { $0.isPast }.sorted { $0.endDay > $1.endDay }
    }

    /// All reminders except one waiting to be deleted.
    private var visibleReminders: [Reminder] {
        guard let pending = pendingDeletion else { return reminders }
        return reminders.filter { $0.id != pending.id }
    }

    /// The single timeline, oldest at the top: past reminders (by end date), the
    /// Today marker, then upcoming ones (soonest first). A month label starts each
    /// month. Trips in progress belong to the current month, just below Today.
    var timeline: [TimelineEntry] {
        Self.timeline(past: pastReminders.reversed(), upcoming: futureReminders, today: Date())
    }

    static func timeline(past: [Reminder], upcoming: [Reminder], today: Date, calendar: Calendar = .current) -> [TimelineEntry] {
        let todayStart = calendar.startOfDay(for: today)
        func month(of date: Date) -> Date {
            calendar.dateInterval(of: .month, for: date)?.start ?? calendar.startOfDay(for: date)
        }

        var entries: [TimelineEntry] = []
        var currentMonth: Date?
        func add(_ entry: TimelineEntry, in entryMonth: Date) {
            if entryMonth != currentMonth {
                entries.append(.month(entryMonth))
                currentMonth = entryMonth
            }
            entries.append(entry)
        }

        for reminder in past {
            add(.past(reminder), in: month(of: reminder.endDay))
        }
        add(.today, in: month(of: todayStart))
        for reminder in upcoming {
            add(.upcoming(reminder), in: month(of: max(reminder.startDay, todayStart)))
        }
        return entries
    }

    /// The reminder to show first when the list sits beside the detail: the next
    /// upcoming one, or the most recent past one if nothing is coming up.
    var defaultReminder: Reminder? {
        futureReminders.first ?? pastReminders.first
    }

    var hasReminders: Bool { !visibleReminders.isEmpty }

    init(reminderStore: any ReminderStoring) {
        self.reminderStore = reminderStore
        self.reminders = reminderStore.reminders
        subscribeToStoreChanges(store: reminderStore)
    }
    
    private func subscribeToStoreChanges<S: ReminderStoring>(store: S) {
        store.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.reminders = self?.reminderStore.reminders ?? []
            }
            .store(in: &cancellables)
    }
    
    func addReminder(_ reminder: Reminder) {
        reminderStore.addReminder(reminder)
    }

    /// Hides the reminder straight away and deletes it after `undoInterval`
    /// unless `undoDelete()` is called first.
    func deleteReminder(_ reminder: Reminder) {
        commitPendingDeletion()
        pendingDeletion = reminder
        deletionTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(Self.undoInterval * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.commitPendingDeletion()
        }
    }

    /// Brings back the reminder that was just deleted.
    func undoDelete() {
        deletionTask?.cancel()
        deletionTask = nil
        pendingDeletion = nil
    }

    /// Makes a pending delete permanent now (e.g. when the app goes to the background).
    func commitPendingDeletion() {
        deletionTask?.cancel()
        deletionTask = nil
        guard let reminder = pendingDeletion else { return }
        pendingDeletion = nil
        reminderStore.deleteReminder(withId: reminder.id)
    }

    /// Refreshes reminders from CloudKit.
    /// Call this method for pull-to-refresh functionality.
    func refresh() async {
        await reminderStore.refresh()
        // Update refresh date to trigger view updates for computed properties like daysRemaining
        lastRefreshDate = Date()
    }
}
