//
//  LocationService.swift
//  DaysToGo
//
//  Created by Claude on 09/11/2025.
//

import Foundation
import CoreLocation
import UIKit
import DaysToGoKit

/// Service for tracking and fetching location data.
///
/// Points are stored one JSON file per day (see `LocationDayStore`). New points are
/// kept in memory and written in batches, rather than rewriting the whole history
/// every time the phone moves 20 metres.
class LocationService: NSObject, LocationFetching {
    private let locationManager = CLLocationManager()
    private let store: LocationDayStore
    private var authorizationContinuation: CheckedContinuation<Void, Error>?
    private var lastRecordedDate: Date?
    private var observers: [NSObjectProtocol] = []

    override init() {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppConstants.appGroupID) else {
            fatalError("Could not access shared app group container")
        }
        self.store = LocationDayStore(
            directory: container.appendingPathComponent("Locations", isDirectory: true),
            legacyFile: container.appendingPathComponent("locations.json")
        )

        super.init()

        // Configure location manager for more frequent updates
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest // Better accuracy for detailed tracking
        locationManager.distanceFilter = 20 // Update every 20 meters (more frequent)
        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.pausesLocationUpdatesAutomatically = false // Keep tracking even when stationary

        // Set last recorded date from most recent location
        if let mostRecent = store.mostRecentPoint() {
            lastRecordedDate = Calendar.current.startOfDay(for: mostRecent.timestamp)
        }

        // Write anything pending before the app may be suspended or closed.
        let center = NotificationCenter.default
        for name in [UIApplication.didEnterBackgroundNotification, UIApplication.willTerminateNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.store.flush()
            })
        }
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
        store.flush()
    }

    func requestAuthorization() async throws {
        let status = locationManager.authorizationStatus

        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            // Already authorized
            return
        case .notDetermined:
            // Request authorization
            return try await withCheckedThrowingContinuation { continuation in
                self.authorizationContinuation = continuation
                locationManager.requestAlwaysAuthorization()
            }
        case .denied, .restricted:
            throw AppError.permissionDenied(service: "Location")
        @unknown default:
            throw AppError.permissionDenied(service: "Location")
        }
    }

    func startTracking() {
        AppLogger.general.info("Starting continuous location tracking (20m distance filter)")
        locationManager.startUpdatingLocation()
    }

    func stopTracking() {
        AppLogger.general.info("Stopping continuous location tracking")
        locationManager.stopUpdatingLocation()
    }

    func fetchLocations(from date: Date, maxCount: Int = 1000) async throws -> [LocationPoint] {
        // Get start and end of the day for the given date
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            return []
        }

        let filtered = store.points(from: startOfDay, to: endOfDay)

        // Sort by timestamp; if there are too many, thin them evenly across the
        // whole day (keeping the first and last) rather than cutting off the end.
        let sorted = filtered.sorted { $0.timestamp < $1.timestamp }
        return Self.evenlySampled(sorted, maxCount: maxCount)
    }

    /// Up to `maxCount` items spread evenly through `items`, always including the first and last.
    static func evenlySampled<T>(_ items: [T], maxCount: Int) -> [T] {
        guard maxCount > 0 else { return [] }
        guard items.count > maxCount else { return items }
        guard maxCount > 1 else { return [items[0]] }
        let step = Double(items.count - 1) / Double(maxCount - 1)
        return (0..<maxCount).map { items[Int((Double($0) * step).rounded())] }
    }

    // MARK: - Private Helpers

    private func addLocation(_ location: CLLocation) {
        let locationPoint = LocationPoint(from: location)
        let calendar = Calendar.current
        let currentDate = calendar.startOfDay(for: location.timestamp)

        // Check if this is the first location of a new day
        let isFirstLocationOfDay = lastRecordedDate == nil || currentDate > lastRecordedDate!

        // Always record first location of the day, regardless of accuracy
        if isFirstLocationOfDay {
            store.append(locationPoint)
            lastRecordedDate = currentDate
            AppLogger.general.info("Added FIRST location of day: \(locationPoint.latitude), \(locationPoint.longitude) at \(locationPoint.timestamp)")
        } else {
            // For subsequent locations, only store those with good accuracy
            guard locationPoint.hasGoodAccuracy else {
                AppLogger.general.info("Skipping location with poor accuracy: \(locationPoint.horizontalAccuracy)m")
                return
            }

            store.append(locationPoint)
            AppLogger.general.debug("Added location: \(locationPoint.latitude), \(locationPoint.longitude) at \(locationPoint.timestamp)")
        }

    }
}

// MARK: - CLLocationManagerDelegate

extension LocationService: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for location in locations {
            addLocation(location)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        AppLogger.general.error("Location manager failed: \(error.localizedDescription)")
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus

        AppLogger.general.info("Location authorization changed: \(status.rawValue)")

        // Handle pending authorization request
        if let continuation = authorizationContinuation {
            authorizationContinuation = nil

            switch status {
            case .authorizedAlways, .authorizedWhenInUse:
                continuation.resume()
            case .denied, .restricted:
                continuation.resume(throwing: AppError.permissionDenied(service: "Location"))
            case .notDetermined:
                // Still waiting, do nothing
                break
            @unknown default:
                continuation.resume(throwing: AppError.permissionDenied(service: "Location"))
            }
        }
    }
}

// MARK: - Storage

/// Stores location points as one JSON file per day (`yyyy-MM-dd.json`) and keeps
/// 90 days. New points are buffered and written when 25 have built up, a minute
/// has passed, or the app goes to the background.
final class LocationDayStore {
    static let retentionDays = 90
    private static let flushCount = 25
    private static let flushInterval: TimeInterval = 60

    private let directory: URL
    private let lock = NSLock()
    private var pending: [LocationPoint] = []
    private var lastFlush = Date()
    private var lastPrunedDay: String?

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    init(directory: URL, legacyFile: URL?) {
        self.directory = directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if let legacyFile { migrate(from: legacyFile) }
        prune()
    }

    func append(_ point: LocationPoint) {
        lock.lock()
        pending.append(point)
        let shouldFlush = pending.count >= Self.flushCount || Date().timeIntervalSince(lastFlush) >= Self.flushInterval
        lock.unlock()
        if shouldFlush { flush() }
    }

    /// Writes buffered points to their day files.
    func flush() {
        lock.lock()
        defer { lock.unlock() }
        lastFlush = Date()
        guard !pending.isEmpty else { return }
        let byDay = Dictionary(grouping: pending) { Self.dayKey(for: $0.timestamp) }
        for (day, points) in byDay {
            write(read(day: day) + points, day: day)
        }
        AppLogger.general.info("Saved \(self.pending.count) location points")
        pending.removeAll()

        let today = Self.dayKey(for: Date())
        if lastPrunedDay != today {
            lastPrunedDay = today
            pruneLocked()
        }
    }

    /// Points with `start <= timestamp < end`, saved or still buffered, in time order.
    func points(from start: Date, to end: Date) -> [LocationPoint] {
        lock.lock()
        defer { lock.unlock() }
        // Read the neighbouring days' files too, in case the time zone changed.
        var days: Set<String> = []
        var day = Calendar.current.date(byAdding: .day, value: -1, to: start) ?? start
        let last = Calendar.current.date(byAdding: .day, value: 1, to: end) ?? end
        while day <= last {
            days.insert(Self.dayKey(for: day))
            day = Calendar.current.date(byAdding: .day, value: 1, to: day) ?? last.addingTimeInterval(1)
        }
        let saved = days.flatMap { read(day: $0) }
        return (saved + pending)
            .filter { $0.timestamp >= start && $0.timestamp < end }
            .sorted { $0.timestamp < $1.timestamp }
    }

    func mostRecentPoint() -> LocationPoint? {
        lock.lock()
        defer { lock.unlock() }
        if let last = pending.last { return last }
        guard let newest = dayFiles().max(by: { $0.lastPathComponent < $1.lastPathComponent }) else { return nil }
        return read(url: newest).max { $0.timestamp < $1.timestamp }
    }

    // MARK: Files

    private static func dayKey(for date: Date) -> String {
        dayFormatter.string(from: date)
    }

    private func url(for day: String) -> URL {
        directory.appendingPathComponent("\(day).json")
    }

    private func dayFiles() -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "json" }
    }

    private func read(day: String) -> [LocationPoint] {
        read(url: url(for: day))
    }

    private func read(url: URL) -> [LocationPoint] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([LocationPoint].self, from: data)) ?? []
    }

    private func write(_ points: [LocationPoint], day: String) {
        do {
            try JSONEncoder().encode(points).write(to: url(for: day), options: .atomic)
        } catch {
            AppLogger.general.error("Error saving locations for \(day): \(error.localizedDescription)")
        }
    }

    /// Moves points from the old single `locations.json` into day files, then deletes it.
    private func migrate(from legacyFile: URL) {
        guard let data = try? Data(contentsOf: legacyFile) else { return }
        guard let points = try? JSONDecoder().decode([LocationPoint].self, from: data) else {
            AppLogger.general.error("Could not read old location file; leaving it in place")
            return
        }
        lock.lock()
        let byDay = Dictionary(grouping: points) { Self.dayKey(for: $0.timestamp) }
        for (day, dayPoints) in byDay {
            let existing = read(day: day)
            let known = Set(existing.map(\.id))
            let merged = (existing + dayPoints.filter { !known.contains($0.id) }).sorted { $0.timestamp < $1.timestamp }
            write(merged, day: day)
        }
        lock.unlock()
        try? FileManager.default.removeItem(at: legacyFile)
        AppLogger.general.info("Migrated \(points.count) location points into \(byDay.count) day files")
    }

    private func prune() {
        lock.lock()
        pruneLocked()
        lock.unlock()
    }

    /// Deletes day files older than the retention period. Call with the lock held.
    private func pruneLocked() {
        guard let cutoffDate = Calendar.current.date(byAdding: .day, value: -Self.retentionDays, to: Date()) else { return }
        let cutoff = Self.dayKey(for: cutoffDate)
        for file in dayFiles() where file.deletingPathExtension().lastPathComponent < cutoff {
            try? FileManager.default.removeItem(at: file)
        }
    }
}
