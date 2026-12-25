//
//  LocationDayStoreTests.swift
//  DaysToGoTests
//

import Foundation
import Testing
import DaysToGoKit
@testable import DaysToGo

struct LocationDayStoreTests {
    private func tempDir() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    }

    private func point(_ date: Date) -> LocationPoint {
        LocationPoint(latitude: 51.5, longitude: -0.12, timestamp: date, horizontalAccuracy: 10)
    }

    @Test func migratesLegacyFileIntoDayFiles() throws {
        let root = tempDir()
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let legacy = root.appendingPathComponent("locations.json")
        let today = Calendar.current.startOfDay(for: Date()).addingTimeInterval(3600)
        let yesterday = today.addingTimeInterval(-86_400)
        try JSONEncoder().encode([point(yesterday), point(today), point(today.addingTimeInterval(60))]).write(to: legacy)

        let store = LocationDayStore(directory: root.appendingPathComponent("Locations"), legacyFile: legacy)

        #expect(!FileManager.default.fileExists(atPath: legacy.path))
        let dayStart = Calendar.current.startOfDay(for: today)
        #expect(store.points(from: dayStart, to: dayStart.addingTimeInterval(86_400)).count == 2)
        #expect(store.points(from: dayStart.addingTimeInterval(-86_400), to: dayStart).count == 1)
    }

    @Test func pendingPointsAreReadableAndFlushedToDisk() {
        let dir = tempDir()
        let start = Calendar.current.startOfDay(for: Date())
        let store = LocationDayStore(directory: dir, legacyFile: nil)
        store.append(point(start.addingTimeInterval(100)))
        #expect(store.points(from: start, to: start.addingTimeInterval(86_400)).count == 1)

        store.flush()
        let reopened = LocationDayStore(directory: dir, legacyFile: nil)
        #expect(reopened.points(from: start, to: start.addingTimeInterval(86_400)).count == 1)
        #expect(reopened.mostRecentPoint() != nil)
    }

    @Test func prunesFilesOlderThanRetention() throws {
        let dir = tempDir()
        let store = LocationDayStore(directory: dir, legacyFile: nil)
        let old = Calendar.current.date(byAdding: .day, value: -(LocationDayStore.retentionDays + 5), to: Date())!
        store.append(point(old))
        store.flush()
        let reopened = LocationDayStore(directory: dir, legacyFile: nil)
        let start = Calendar.current.startOfDay(for: old)
        #expect(reopened.points(from: start, to: start.addingTimeInterval(86_400)).isEmpty)
    }

    @Test func evenlySampledKeepsFirstAndLast() {
        let items = Array(0..<5000)
        let sampled = LocationService.evenlySampled(items, maxCount: 1000)
        #expect(sampled.count == 1000)
        #expect(sampled.first == 0)
        #expect(sampled.last == 4999)
        #expect(LocationService.evenlySampled([1, 2, 3], maxCount: 10) == [1, 2, 3])
    }
}
