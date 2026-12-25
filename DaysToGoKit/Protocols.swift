//
//  Protocols.swift
//  DaysToGoKit
//
//  Created by Claude on 07/11/2025.
//

import Foundation
import Combine
import UIKit
import EventKit

// MARK: - Storage Protocol

/// Protocol for managing reminder storage and persistence.
/// All conforming types must be MainActor-isolated as they manage UI-bound state.
@MainActor
public protocol ReminderStoring: ObservableObject {
    /// The current list of reminders.
    var reminders: [Reminder] { get }

    /// Adds a new reminder to the store.
    /// - Parameter reminder: The reminder to add.
    func addReminder(_ reminder: Reminder)

    /// Updates an existing reminder in the store.
    /// - Parameter reminder: The reminder with updated values.
    func updateReminder(_ reminder: Reminder)

    /// Deletes a reminder from the store.
    /// - Parameter id: The unique identifier of the reminder to delete.
    func deleteReminder(withId id: UUID)

    /// Refreshes reminders from the remote data source (CloudKit).
    /// Use this for pull-to-refresh functionality.
    func refresh() async
}

// MARK: - Photo Service Protocol

/// Protocol for fetching photos from the device's photo library.
public protocol PhotoFetching {
    /// Requests authorization to access the photo library.
    /// - Throws: `AppError.permissionDenied` if authorization is denied.
    func requestAuthorization() async throws

    /// Fetches photos taken on a specific date.
    /// - Parameters:
    ///   - date: The date to fetch photos from.
    ///   - maxCount: Maximum number of photos to return.
    /// - Returns: An array of UIImage objects.
    /// - Throws: `AppError` if the operation fails.
    func fetchPhotos(from date: Date, maxCount: Int) async throws -> [UIImage]
}

// MARK: - Calendar Service Protocol

/// Protocol for fetching calendar data from the device.
public protocol CalendarFetching {
    /// Requests authorization to access calendar data.
    /// - Throws: `AppError.permissionDenied` if authorization is denied.
    func requestAuthorization() async throws

    /// Fetches all available calendars.
    /// - Returns: An array of EKCalendar objects.
    /// - Throws: `AppError` if the operation fails.
    func fetchCalendars() async throws -> [EKCalendar]

    /// Fetches events for a specific date from specified calendars.
    /// - Parameters:
    ///   - date: The date to fetch events for.
    ///   - calendars: The calendars to search within.
    /// - Returns: An array of EKEvent objects.
    /// - Throws: `AppError` if the operation fails.
    func fetchEvents(from date: Date, in calendars: [EKCalendar]) async throws -> [EKEvent]
}

// MARK: - News Summary Service Protocol

/// Protocol for producing (and caching) AI summaries of the news on a given day.
public protocol NewsSummaryFetching {
    /// Whether the service is configured (e.g. an API key has been provided).
    var isConfigured: Bool { get }

    /// Returns a previously stored summary without making a network request.
    func cachedSummary(for date: Date, country: String) async -> NewsSummary?

    /// Returns the summary for a day, using the stored copy unless `forceRefresh` is true.
    /// - Parameters:
    ///   - date: The day to summarise.
    ///   - country: The user's country, used to prioritise national news. Empty means worldwide.
    ///   - forceRefresh: Ignore any stored copy and generate a new summary.
    /// - Throws: An error if the summary can't be generated.
    func summary(for date: Date, country: String, forceRefresh: Bool) async throws -> NewsSummary
}

// MARK: - Location Service Protocol

/// Protocol for fetching and tracking location data.
public protocol LocationFetching {
    /// Requests location tracking authorization from the user.
    /// - Throws: `AppError` if authorization is denied or fails.
    func requestAuthorization() async throws

    /// Starts tracking significant location changes in the background.
    /// This is battery efficient and only records significant movements.
    func startTracking()

    /// Stops tracking location changes.
    func stopTracking()

    /// Fetches location points from a specific date (within 24 hours).
    /// - Parameters:
    ///   - date: The date to fetch locations from.
    ///   - maxCount: Maximum number of location points to return, spread evenly across the day (default: 1000).
    /// - Returns: An array of LocationPoint objects from that date.
    /// - Throws: `AppError` if the operation fails.
    func fetchLocations(from date: Date, maxCount: Int) async throws -> [LocationPoint]
}
