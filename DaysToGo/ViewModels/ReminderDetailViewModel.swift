//
//  ReminderDetailViewModel.swift
//  DaysToGo
//
//  Created by Jon Wright on 01/11/2025.
//

import Foundation
import SwiftUI
import EventKit
import CloudKit
import Combine
import DaysToGoKit

// MARK: - ViewModel

@MainActor
class ReminderDetailViewModel: ObservableObject {
    @Published var reminder: Reminder
    @Published var reflectionPhotos: [UIImage] = []
    @Published var calendarEvents: [CalendarEventViewModel] = []
    @Published var newsSummary: NewsSummary?
    @Published var newsError: String?
    @Published var locationPoints: [LocationPoint] = []
    @Published var isLoadingPhotos = false
    @Published var isLoadingEvents = false
    @Published var isLoadingNews = false
    @Published var isLoadingLocations = false
    @Published var alertError: AppError?
    /// Which day of a multi-day reminder is shown (index into `browsableDays`).
    @Published var selectedDayIndex: Int = 0

    private let reminderStore: any ReminderStoring
    private let photoService: any PhotoFetching
    private let calendarService: any CalendarFetching
    private let newsService: any NewsSummaryFetching
    private let countryProvider: @MainActor () -> String
    private let locationService: any LocationFetching

    // Cache keys to avoid redundant API calls
    private var cachedReflectionDate: Date?
    private var cachedCalendarIDs: Set<String>?

    /// Returns the appropriate date for fetching data:
    /// - For past reminders (History view): Uses the actual reminder date
    /// - For future/today reminders (Reminders view): Uses the reflection date
    var dateForDataFetching: Date? {
        let days = browsableDays
        if !days.isEmpty {
            return days[min(max(selectedDayIndex, 0), days.count - 1)]
        }
        if reminder.daysRemaining < 0 {
            // Past event - use the actual reminder date to show what happened on that day
            return reminder.date
        } else {
            // Future/today event - use the reflection date to show what happened on the corresponding past date
            return reminder.reflectionDate
        }
    }

    /// Days you can flip through: the days of a multi-day reminder that have
    /// happened so far. Empty for single-day reminders and ones not yet started.
    var browsableDays: [Date] {
        guard reminder.isMultiDay, reminder.daysRemaining <= 0 else { return [] }
        return reminder.elapsedDays
    }

    var isBrowsingDays: Bool { !browsableDays.isEmpty }

    /// Finished trips open on the first day; trips in progress open on today.
    private static func initialDayIndex(for reminder: Reminder) -> Int {
        guard reminder.isMultiDay, reminder.daysRemaining <= 0 else { return 0 }
        return reminder.isInProgress ? max(0, reminder.elapsedDays.count - 1) : 0
    }

    /// Moves to another day; returns false if `index` is out of range.
    @discardableResult
    func selectDay(_ index: Int) -> Bool {
        guard browsableDays.indices.contains(index), index != selectedDayIndex else { return false }
        selectedDayIndex = index
        return true
    }

    /// Initializes the view model with explicit service dependencies.
    /// - Parameters:
    ///   - reminder: The reminder to display.
    ///   - reminderStore: The store managing reminders.
    ///   - photoService: The service for fetching photos.
    ///   - calendarService: The service for fetching calendar events.
    ///   - newsService: The service for AI news summaries.
    ///   - locationService: The service for fetching location data.
    init(
        reminder: Reminder,
        reminderStore: any ReminderStoring,
        photoService: any PhotoFetching,
        calendarService: any CalendarFetching,
        newsService: any NewsSummaryFetching,
        locationService: any LocationFetching,
        countryProvider: @escaping @MainActor () -> String = { UserProfileStore.shared.profile.country }
    ) {
        self.reminder = reminder
        self.selectedDayIndex = Self.initialDayIndex(for: reminder)
        self.reminderStore = reminderStore
        self.photoService = photoService
        self.calendarService = calendarService
        self.newsService = newsService
        self.countryProvider = countryProvider
        self.locationService = locationService
    }

    /// Convenience initializer using the shared service container.
    /// - Parameters:
    ///   - reminder: The reminder to display.
    ///   - container: The service container. Defaults to the shared instance.
    convenience init(
        reminder: Reminder,
        container: ServiceContainer? = nil
    ) {
        let services = container ?? .shared
        self.init(
            reminder: reminder,
            reminderStore: services.reminderStore,
            photoService: services.photoService,
            calendarService: services.calendarService,
            newsService: services.newsService,
            locationService: services.locationService
        )
    }

    /// Convenience initializer with a specific reminder store.
    /// Uses the shared service container for photo, calendar, history, and location services.
    /// - Parameters:
    ///   - reminder: The reminder to display.
    ///   - reminderStore: The store managing reminders.
    convenience init(
        reminder: Reminder,
        reminderStore: any ReminderStoring
    ) {
        self.init(
            reminder: reminder,
            reminderStore: reminderStore,
            photoService: ServiceContainer.shared.photoService,
            calendarService: ServiceContainer.shared.calendarService,
            newsService: ServiceContainer.shared.newsService,
            locationService: ServiceContainer.shared.locationService
        )
    }

    func loadPhotosAndCalendarEvents(calendarPrefs: CalendarPreferences) {
        guard let fetchDate = dateForDataFetching else { return }

        let calendarIDSet = calendarPrefs.enabledCalendarIDs

        // Check if we need to reload data
        let shouldReloadPhotos = cachedReflectionDate != fetchDate
        let shouldReloadEvents = cachedReflectionDate != fetchDate || cachedCalendarIDs != calendarIDSet
        let shouldReloadNews = cachedReflectionDate != fetchDate
        let shouldReloadLocations = cachedReflectionDate != fetchDate

        // Update cache keys
        cachedReflectionDate = fetchDate
        cachedCalendarIDs = calendarIDSet

        if shouldReloadPhotos {
            Task {
                isLoadingPhotos = true
                defer { if isCurrent(fetchDate) { isLoadingPhotos = false } }
                do {
                    let photos = try await photoService.fetchPhotos(from: fetchDate, maxCount: 4)
                    guard isCurrent(fetchDate) else { return }
                    reflectionPhotos = photos
                } catch let error as AppError {
                    if self.alertError == nil {
                        self.alertError = error
                    }
                } catch {
                    if self.alertError == nil {
                        self.alertError = .underlying(error)
                    }
                }
            }
        }

        if shouldReloadEvents {
            Task {
                isLoadingEvents = true
                defer { if isCurrent(fetchDate) { isLoadingEvents = false } }
                do {
                    let allCalendars = try await calendarService.fetchCalendars()
                    let enabledCalendars = allCalendars.filter {
                        calendarIDSet.contains($0.calendarIdentifier)
                    }
                    let events = try await calendarService.fetchEvents(from: fetchDate, in: enabledCalendars)
                    guard isCurrent(fetchDate) else { return }
                    calendarEvents = events.map { CalendarEventViewModel(event: $0) }
                } catch let error as AppError {
                    if self.alertError == nil {
                        self.alertError = error
                    }
                } catch {
                    if self.alertError == nil {
                        self.alertError = .underlying(error)
                    }
                }
            }
        }

        if shouldReloadNews {
            loadNewsSummary()
        }

        if shouldReloadLocations {
            Task {
                isLoadingLocations = true
                defer { if isCurrent(fetchDate) { isLoadingLocations = false } }
                do {
                    let locations = try await locationService.fetchLocations(from: fetchDate, maxCount: 1000)
                    guard isCurrent(fetchDate) else { return }
                    self.locationPoints = locations
                    AppLogger.general.info("Fetched \(locations.count) location points for fetch date")
                } catch {
                    // Silently fail for locations - not critical, may not have data yet
                    AppLogger.general.error("Failed to fetch locations: \(error.localizedDescription)")
                }
            }
        }
    }
    
    /// False once the user has flipped to another day, so late results are dropped.
    private func isCurrent(_ date: Date) -> Bool {
        date == dateForDataFetching
    }

    // MARK: - News Summary

    private var newsTask: Task<Void, Never>?

    /// Loads the news summary for the data date. Uses the stored copy when there is one,
    /// so the DeepSeek API is only called the first time (or when `forceRefresh` is true).
    func loadNewsSummary(forceRefresh: Bool = false) {
        guard let fetchDate = dateForDataFetching else { return }
        let country = countryProvider()

        newsTask?.cancel()
        newsTask = Task {
            newsError = nil

            if !forceRefresh, let cached = await newsService.cachedSummary(for: fetchDate, country: country) {
                newsSummary = cached
                return
            }
            if !forceRefresh { newsSummary = nil }

            isLoadingNews = true
            defer { isLoadingNews = false }
            do {
                let summary = try await newsService.summary(for: fetchDate, country: country, forceRefresh: forceRefresh)
                guard !Task.isCancelled else { return }
                newsSummary = summary
            } catch {
                guard !Task.isCancelled else { return }
                newsError = error.localizedDescription
                AppLogger.general.error("Failed to load news summary: \(error.localizedDescription)")
            }
        }
    }

    func deleteReminder() {
        reminderStore.deleteReminder(withId: reminder.id)
    }
    
    func updateReminder(_ updatedReminder: Reminder) {
        reminderStore.updateReminder(updatedReminder)
        self.reminder = updatedReminder
        self.selectedDayIndex = Self.initialDayIndex(for: updatedReminder)
    }
}
