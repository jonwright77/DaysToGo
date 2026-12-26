//
//  ReminderStore.swift
//  DaysToGo
//
//  Created by Jon Wright on 23/07/2025.
//

import Foundation
import CloudKit
import Combine
import DaysToGoKit
import OSLog

/// Sync state for the reminder store.
enum SyncState: Equatable {
    case synced
    case syncing
    case offline
    case error(String)

    static func == (lhs: SyncState, rhs: SyncState) -> Bool {
        switch (lhs, rhs) {
        case (.synced, .synced), (.syncing, .syncing), (.offline, .offline):
            return true
        case (.error(let lhs), .error(let rhs)):
            return lhs == rhs
        default:
            return false
        }
    }
}

@MainActor
class ReminderStore: ReminderStoring, ObservableObject {
    @Published var reminders: [Reminder] = [] {
        didSet {
            saveRemindersToFile()
            notifyChanges()
        }
    }

    @Published var syncState: SyncState = .synced
    
    private let container = CKContainer.default()
    /// Reminders live in the user's private iCloud database.
    private var database: CKDatabase { container.privateCloudDatabase }
    /// Earlier versions stored reminders in the public database; used only to remove those copies.
    private var legacyPublicDatabase: CKDatabase { container.publicCloudDatabase }
    private let fileURL: URL
    private let defaults = UserDefaults.standard

    // MARK: Sync bookkeeping

    private static let syncedIDsKey = "privateSyncedReminderIDs"
    private static let pendingDeletionIDsKey = "privatePendingDeletionReminderIDs"
    private static let legacyCleanupDoneKey = "legacyPublicRemindersRemoved"

    /// Reminders known to be in iCloud. One of these missing from a fetch was
    /// deleted on another device, so it is removed here instead of uploaded again.
    private var syncedIDs: Set<UUID> {
        get { Self.loadIDs(defaults, key: Self.syncedIDsKey) }
        set { Self.saveIDs(newValue, defaults, key: Self.syncedIDsKey) }
    }

    /// Reminders deleted here whose iCloud delete hasn't succeeded yet (e.g. offline).
    private var pendingDeletionIDs: Set<UUID> {
        get { Self.loadIDs(defaults, key: Self.pendingDeletionIDsKey) }
        set { Self.saveIDs(newValue, defaults, key: Self.pendingDeletionIDsKey) }
    }

    // MARK: Record helpers

    /// Saves one record, overwriting the server copy, and throws if it failed.
    private static func save(_ record: CKRecord, in database: CKDatabase) async throws {
        let (results, _) = try await database.modifyRecords(saving: [record], deleting: [], savePolicy: .allKeys)
        if case .failure(let error)? = results[record.recordID] { throw error }
    }

    /// Deletes one record. Succeeds if the record is already gone.
    private static func delete(_ recordID: CKRecord.ID, in database: CKDatabase) async throws {
        do {
            let (_, results) = try await database.modifyRecords(saving: [], deleting: [recordID])
            if case .failure(let error)? = results[recordID] { throw error }
        } catch let error as CKError where error.code == .unknownItem {
            return
        }
    }

    private static func loadIDs(_ defaults: UserDefaults, key: String) -> Set<UUID> {
        Set((defaults.stringArray(forKey: key) ?? []).compactMap(UUID.init(uuidString:)))
    }

    private static func saveIDs(_ ids: Set<UUID>, _ defaults: UserDefaults, key: String) {
        defaults.set(ids.map(\.uuidString), forKey: key)
    }

    nonisolated init() {
        guard let documentsDirectory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppConstants.appGroupID) else {
            fatalError("Could not access shared app group container. Make sure the App Group is configured correctly.")
        }
        self.fileURL = documentsDirectory.appendingPathComponent(AppConstants.remindersFileName)
        Self.backUpBeforePrivateSync(fileURL)

        Task { @MainActor in
            self.loadRemindersFromFile()

            NotificationCenter.default.addObserver(self, selector: #selector(self.handleRemoteNotification(_:)), name: .cloudKitNotification, object: nil)

            await self.fetchReminders()
            await self.subscribeToChanges()
        }
    }

    /// Keeps a copy of the reminders file from before the move to the private
    /// database (once), in the app's Documents folder.
    nonisolated private static func backUpBeforePrivateSync(_ fileURL: URL) {
        let fileManager = FileManager.default
        guard let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let backup = documents.appendingPathComponent("reminders-before-private-sync.json")
        guard fileManager.fileExists(atPath: fileURL.path), !fileManager.fileExists(atPath: backup.path) else { return }
        do {
            try fileManager.copyItem(at: fileURL, to: backup)
        } catch {
            AppLogger.cloudKit.error("Couldn't back up reminders: \(error.localizedDescription)")
        }
    }

    // MARK: - Local File Persistence
    private func loadRemindersFromFile() {
        guard let data = try? Data(contentsOf: fileURL), 
              let decoded = try? JSONDecoder().decode([Reminder].self, from: data) else {
            return
        }
        self.reminders = decoded
    }
    
    private func saveRemindersToFile() {
        do {
            let data = try JSONEncoder().encode(reminders)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            AppLogger.cloudKit.error("Error saving reminders to file: \(error.localizedDescription)")
        }
    }

    /// Notifies observers that reminders have changed.
    /// Posts a notification that triggers widget refresh.
    private func notifyChanges() {
        NotificationCenter.default.post(name: .remindersDidChange, object: nil)
    }

    // MARK: - CloudKit Operations
    func fetchReminders() async {
        syncState = .syncing
        let query = CKQuery(recordType: Reminder.recordType, predicate: NSPredicate(value: true))
        do {
            // Finish deletes made while offline first, so the fetch doesn't see them.
            await retryPendingDeletions()

            // Read every page of results, not just the first.
            var records: [CKRecord] = []
            do {
                var page = try await database.records(matching: query)
                records += page.matchResults.compactMap { try? $0.1.get() }
                while let cursor = page.queryCursor {
                    page = try await database.records(continuingMatchFrom: cursor)
                    records += page.matchResults.compactMap { try? $0.1.get() }
                }
            } catch let error as CKError where error.code == .unknownItem {
                // The record type doesn't exist yet: nothing has been saved to this
                // database, so upload what's on the device.
                AppLogger.cloudKit.info("No reminders in iCloud yet")
            }
            let cloudReminders = records.compactMap(Reminder.init)

            mergeReminders(cloudReminders: cloudReminders)
            handleRecurringReminders()
            rescheduleNotifications()
            syncState = .synced
            await removeLegacyPublicCopies(confirmedInPrivate: Set(cloudReminders.map(\.id)))
        } catch let error as CKError {
            if error.code == .networkUnavailable || error.code == .networkFailure {
                syncState = .offline
                AppLogger.cloudKit.warning("Network unavailable, working offline")
            } else {
                syncState = .error(error.localizedDescription)
                AppLogger.cloudKit.error("Error fetching reminders: \(error.localizedDescription)")
            }
        } catch {
            syncState = .error(error.localizedDescription)
            AppLogger.cloudKit.error("Error fetching reminders: \(error.localizedDescription)")
        }
    }

    /// Merges cloud reminders with local reminders using conflict resolution.
    /// - Parameter cloudReminders: Reminders fetched from CloudKit.
    private func mergeReminders(cloudReminders: [Reminder]) {
        let pending = pendingDeletionIDs
        let cloudByID = Dictionary(cloudReminders.filter { !pending.contains($0.id) }.map { ($0.id, $0) },
                                   uniquingKeysWith: { first, _ in first })
        let previouslySynced = syncedIDs
        var merged: [UUID: Reminder] = cloudByID
        var toUpload: [Reminder] = []

        for local in reminders {
            if let cloud = cloudByID[local.id] {
                // Both have it: keep the most recently modified version.
                if local.modifiedAt > cloud.modifiedAt {
                    merged[local.id] = local
                    toUpload.append(local)
                }
            } else if previouslySynced.contains(local.id) {
                // It was in iCloud before and isn't now: deleted on another device.
                AppLogger.cloudKit.info("Reminder \(local.id) was deleted elsewhere; removing it here")
                NotificationService.cancel(for: local)
            } else {
                // Never uploaded (created offline, or from before private sync).
                merged[local.id] = local
                toUpload.append(local)
            }
        }

        syncedIDs = Set(cloudByID.keys)
        reminders = merged.values.sorted { $0.date < $1.date }
        for reminder in toUpload { upload(reminder) }
        AppLogger.cloudKit.info("Merge complete: \(self.reminders.count) total reminders, \(toUpload.count) to upload")
    }

    /// Saves a reminder to iCloud, overwriting the server copy (the app resolves
    /// conflicts itself by modification date before saving).
    private func upload(_ reminder: Reminder) {
        Task {
            do {
                try await Self.save(reminder.record, in: database)
                var ids = syncedIDs
                ids.insert(reminder.id)
                syncedIDs = ids
            } catch {
                AppLogger.cloudKit.error("Failed to save reminder \(reminder.id) to iCloud: \(error.localizedDescription)")
            }
        }
    }

    /// Deletes reminders from iCloud that were deleted here while offline.
    private func retryPendingDeletions() async {
        for id in pendingDeletionIDs {
            await deleteFromCloud(id: id)
        }
    }

    private func deleteFromCloud(id: UUID) async {
        let recordID = CKRecord.ID(recordName: id.uuidString, zoneID: .default)
        do {
            try await Self.delete(recordID, in: database)
            markDeleted(id)
        } catch {
            AppLogger.cloudKit.error("Error deleting reminder from iCloud (will retry): \(error.localizedDescription)")
        }
    }

    private func markDeleted(_ id: UUID) {
        var pending = pendingDeletionIDs
        pending.remove(id)
        pendingDeletionIDs = pending
        var synced = syncedIDs
        synced.remove(id)
        syncedIDs = synced
    }

    /// Earlier versions saved reminders to the public database, where other users
    /// could read them. Once a reminder is confirmed in the private database, its
    /// public copy is deleted. Runs until every local reminder has been handled.
    private func removeLegacyPublicCopies(confirmedInPrivate: Set<UUID>) async {
        guard !defaults.bool(forKey: Self.legacyCleanupDoneKey) else { return }
        let local = Set(reminders.map(\.id))
        let ready = local.intersection(confirmedInPrivate)
        let recordIDs = ready.map { CKRecord.ID(recordName: $0.uuidString, zoneID: .default) }
        guard !recordIDs.isEmpty else {
            if local.isEmpty { defaults.set(true, forKey: Self.legacyCleanupDoneKey) }
            return
        }

        var removed = 0
        var failed = false
        for id in recordIDs {
            do {
                try await Self.delete(id, in: legacyPublicDatabase)
                removed += 1
            } catch {
                failed = true
                AppLogger.cloudKit.error("Couldn't remove public copy \(id.recordName): \(error.localizedDescription)")
            }
        }
        AppLogger.cloudKit.info("Checked \(removed) reminders for public copies")
        if !failed && ready == local {
            defaults.set(true, forKey: Self.legacyCleanupDoneKey)
        }
    }

    /// Makes this device's pending notifications match the reminders, including
    /// ones that arrived from or changed on another device.
    private func rescheduleNotifications() {
        for reminder in reminders {
            NotificationService.schedule(for: reminder)
        }
    }

    func addReminder(_ reminder: Reminder) {
        reminders.append(reminder)
        NotificationService.schedule(for: reminder)
        upload(reminder)
    }

    func updateReminder(_ reminder: Reminder) {
        guard let index = reminders.firstIndex(where: { $0.id == reminder.id }) else { return }

        var updatedReminder = reminder
        updatedReminder.modifiedAt = Date()
        reminders[index] = updatedReminder

        NotificationService.schedule(for: updatedReminder)
        upload(updatedReminder)
    }

    func deleteReminder(withId id: UUID) {
        guard let reminder = reminders.first(where: { $0.id == id }) else { return }
        NotificationService.cancel(for: reminder)
        reminders.removeAll { $0.id == id }
        // Remember the delete until iCloud confirms it, so a fetch made while
        // offline doesn't bring the reminder back.
        var pending = pendingDeletionIDs
        pending.insert(id)
        pendingDeletionIDs = pending

        Task {
            await deleteFromCloud(id: id)
        }
    }

    /// Creates next-year copies of any annually-repeating reminders that have passed,
    /// provided no future occurrence with the same title already exists.
    private func handleRecurringReminders() {
        let cal = Calendar.current
        var toAdd: [Reminder] = []

        for reminder in reminders where reminder.repeatsAnnually && reminder.isPast {
            guard let next = reminder.shifted(byYears: 1) else { continue }
            let nextDate = next.date
            let nextDay = cal.startOfDay(for: nextDate)
            let alreadyExists = reminders.contains { cal.startOfDay(for: $0.date) == nextDay && $0.title == reminder.title }
            guard !alreadyExists else { continue }

            let nextReminder = Reminder(
                title: reminder.title,
                date: nextDate,
                endDate: next.endDate,
                description: reminder.description,
                backgroundColor: reminder.backgroundColor,
                notificationsEnabled: reminder.notificationsEnabled,
                notifyDaysBefore: reminder.notifyDaysBefore,
                repeatsAnnually: true
            )
            toAdd.append(nextReminder)
            AppLogger.general.info("Recurring reminder '\(reminder.title)' rolled over to \(nextDate)")
        }

        for r in toAdd {
            addReminder(r)
        }
    }

    /// Refreshes reminders from CloudKit.
    /// This is used for pull-to-refresh functionality.
    func refresh() async {
        await fetchReminders()
    }

    // MARK: - Subscription
    
    private func subscribeToChanges() async {
        let subscriptionID = "reminders_changed"
        
        // Check if subscription already exists
        if let subscriptions = try? await database.allSubscriptions(), subscriptions.contains(where: { $0.subscriptionID == subscriptionID }) {
            return
        }
        
        let subscription = CKQuerySubscription(recordType: Reminder.recordType, predicate: NSPredicate(value: true), subscriptionID: subscriptionID, options: [.firesOnRecordCreation, .firesOnRecordUpdate, .firesOnRecordDeletion])
        
        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        subscription.notificationInfo = notificationInfo
        
        do {
            _ = try await database.save(subscription)
        } catch {
            AppLogger.cloudKit.error("Error saving subscription: \(error.localizedDescription)")
        }
    }
    
    @objc func handleRemoteNotification(_ notification: Notification) {
        guard let userInfo = notification.userInfo else { return }
        
        if let _ = CKQueryNotification(fromRemoteNotificationDictionary: userInfo) {
            Task {
                await fetchReminders()
            }
        }
    }
}
