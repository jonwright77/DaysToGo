//
//  NewsSummary.swift
//  DaysToGoKit
//

import Foundation

// MARK: - NewsSummary Model

/// An AI-generated summary of real news articles published on a particular day,
/// prioritising the user's country.
public struct NewsSummary: Codable, Hashable {
    /// A news article the summary was built from.
    public struct Source: Codable, Hashable, Identifiable {
        public let id: Int
        public let title: String
        public let url: URL
        /// The outlet, e.g. "bbc.co.uk" or "The Guardian".
        public let outlet: String
        /// True when the article came from the user's country.
        public let isLocal: Bool

        public init(id: Int, title: String, url: URL, outlet: String, isLocal: Bool) {
            self.id = id
            self.title = title
            self.url = url
            self.outlet = outlet
            self.isLocal = isLocal
        }
    }

    /// One story in the summary.
    public struct Item: Codable, Hashable, Identifiable {
        public var id: String { headline }
        public let headline: String
        public let summary: String
        /// True for news from the user's country, false for international news.
        public let isLocal: Bool
        /// IDs of the `sources` this story is based on.
        public let sourceIDs: [Int]

        public init(headline: String, summary: String, isLocal: Bool, sourceIDs: [Int]) {
            self.headline = headline
            self.summary = summary
            self.isLocal = isLocal
            self.sourceIDs = sourceIDs
        }
    }

    /// The day summarised, as `yyyy-MM-dd` in the user's calendar.
    public let day: String
    /// The country the summary was prioritised for (empty means worldwide).
    public let country: String
    public let items: [Item]
    public let sources: [Source]
    /// Optional note, e.g. when few stories were found for the day.
    public let note: String?
    public let generatedAt: Date
    public let model: String

    public init(day: String, country: String, items: [Item], sources: [Source], note: String? = nil, generatedAt: Date = Date(), model: String) {
        self.day = day
        self.country = country
        self.items = items
        self.sources = sources
        self.note = note
        self.generatedAt = generatedAt
        self.model = model
    }

    /// The sources cited by an item.
    public func sources(for item: Item) -> [Source] {
        item.sourceIDs.compactMap { id in sources.first { $0.id == id } }
    }

    /// Formats a date as the `day` key (`yyyy-MM-dd`) in the current calendar.
    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
