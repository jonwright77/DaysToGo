//
//  MockServices.swift
//  DaysToGoTests
//
//  Created by Jon Wright on 01/11/2025.
//

import Foundation
import EventKit
import SwiftUI
import DaysToGoKit
@testable import DaysToGo

@MainActor
class MockReminderStore: ReminderStoring {
    @Published var reminders: [Reminder]

    init(reminders: [Reminder] = []) {
        self.reminders = reminders
    }

    func addReminder(_ reminder: Reminder) {
        reminders.append(reminder)
    }

    func updateReminder(_ reminder: Reminder) {
        if let index = reminders.firstIndex(where: { $0.id == reminder.id }) {
            reminders[index] = reminder
        }
    }

    func deleteReminder(withId id: UUID) {
        reminders.removeAll { $0.id == id }
    }

    func refresh() async {
        // Mock implementation - does nothing in tests
    }
}

class MockPhotoService: PhotoFetching {
    var shouldThrowError = false
    var photosToReturn: [UIImage] = []
    
    func requestAuthorization() async throws {
        if shouldThrowError {
            throw AppError.permissionDenied(service: "Photos")
        }
    }
    
    func fetchPhotos(from date: Date, maxCount: Int) async throws -> [UIImage] {
        if shouldThrowError {
            throw AppError.underlying(NSError(domain: "PhotoFetchError", code: 1))
        }
        return photosToReturn
    }
}

class MockCalendarService: CalendarFetching {
    var shouldThrowError = false
    var calendarsToReturn: [EKCalendar] = []
    var eventsToReturn: [EKEvent] = []

    func requestAuthorization() async throws {
        if shouldThrowError {
            throw AppError.permissionDenied(service: "Calendar")
        }
    }

    func fetchCalendars() async throws -> [EKCalendar] {
        if shouldThrowError {
            throw AppError.underlying(NSError(domain: "CalendarFetchError", code: 1))
        }
        return calendarsToReturn
    }

    func fetchEvents(from date: Date, in calendars: [EKCalendar]) async throws -> [EKEvent] {
        if shouldThrowError {
            throw AppError.underlying(NSError(domain: "EventFetchError", code: 1))
        }
        return eventsToReturn
    }
}

class MockNewsSummaryService: NewsSummaryFetching {
    var isConfigured = true
    var shouldThrowError = false
    var cached: NewsSummary?
    var summaryToReturn = NewsSummary(day: "2025-01-01", country: "", items: [.init(headline: "Mock", summary: "Mock summary", isLocal: true, sourceIDs: [])], sources: [], model: "mock")
    private(set) var fetchCount = 0

    func cachedSummary(for date: Date, country: String) async -> NewsSummary? {
        cached
    }

    func summary(for date: Date, country: String, forceRefresh: Bool) async throws -> NewsSummary {
        if !forceRefresh, let cached { return cached }
        if shouldThrowError {
            throw AppError.underlying(NSError(domain: "NewsSummaryError", code: 1))
        }
        fetchCount += 1
        cached = summaryToReturn
        return summaryToReturn
    }
}

class MockLocationService: LocationFetching {
    var shouldThrowError = false
    var locationsToReturn: [LocationPoint] = []
    var isTracking = false

    func requestAuthorization() async throws {
        if shouldThrowError {
            throw AppError.permissionDenied(service: "Location")
        }
    }

    func startTracking() {
        isTracking = true
    }

    func stopTracking() {
        isTracking = false
    }

    func fetchLocations(from date: Date, maxCount: Int) async throws -> [LocationPoint] {
        if shouldThrowError {
            throw AppError.underlying(NSError(domain: "LocationFetchError", code: 1))
        }
        return Array(locationsToReturn.prefix(maxCount))
    }
}
