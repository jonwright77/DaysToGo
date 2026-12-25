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
    @Published var selectedView: ReminderViewMode = .reminders
    /// A reminder deleted from the list that can still be restored with Undo.
    @Published private(set) var pendingDeletion: Reminder?
    private var deletionTask: Task<Void, Never>?
    /// How long Undo is offered before the delete is made permanent.
    static let undoInterval: TimeInterval = 5

    enum ReminderViewMode {
        case reminders  // Future and today
        case history    // Past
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

    /// Returns the appropriate list based on selected view
    var displayedReminders: [Reminder] {
        switch selectedView {
        case .reminders:
            return futureReminders
        case .history:
            return pastReminders
        }
    }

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
