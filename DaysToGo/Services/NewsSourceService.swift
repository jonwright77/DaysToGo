//
//  NewsSourceService.swift
//  DaysToGo
//
//  Finds real news stories published on a given day:
//  - GDELT (api.gdeltproject.org): headlines from outlets in the user's country (2017 onwards)
//  - Wikipedia "Portal:Current events/<date>": curated world news with links to articles
//  - Google News search (news.google.com RSS): stories matching the user's interests,
//    from the edition for their country
//  All are free and need no API key.
//

import Foundation
import DaysToGoKit

/// A raw news story before summarising.
struct NewsStory: Hashable {
    let title: String
    let url: URL
    let outlet: String
    let isLocal: Bool
    /// Found by searching for one of the user's interests.
    var matchesInterest: Bool = false
}

/// Stories found for one day, by where they came from.
struct DayStories {
    var interest: [NewsStory] = []
    var local: [NewsStory] = []
    var world: [NewsStory] = []

    var isEmpty: Bool { interest.isEmpty && local.isEmpty && world.isEmpty }
}

struct NewsSourceService {
    private let session: URLSession
    private static let userAgent = "DaysToGo/1.0 (iOS)"

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Stories matching the user's interests, stories from their country, and world
    /// stories for the day. Throws only if every source fails (e.g. offline).
    func stories(for date: Date, country: String, interestQueries: [String] = []) async throws -> DayStories {
        async let interestResult = capture { try await interestStories(for: date, country: country, queries: interestQueries) }
        async let localResult = capture { try await gdeltStories(for: date, country: country) }
        async let worldResult = capture { try await wikipediaStories(for: date) }
        let (interest, local, world) = await (interestResult, localResult, worldResult)

        if case .failure(let error) = local, case .failure = world, case .failure = interest {
            throw error
        }
        return DayStories(
            interest: (try? interest.get()) ?? [],
            local: (try? local.get()) ?? [],
            world: (try? world.get()) ?? []
        )
    }

    // MARK: - Google News (interests)

    /// Most stories taken for each interest search.
    static let maxStoriesPerInterest = 12

    /// Searches Google News for each query on the given day. Every query is tried
    /// even if others fail; duplicates across queries are dropped.
    private func interestStories(for date: Date, country: String, queries: [String]) async throws -> [NewsStory] {
        guard !queries.isEmpty else { return [] }
        let results = await withTaskGroup(of: (Int, Result<[NewsStory], Error>).self) { group in
            for (index, query) in queries.enumerated() {
                group.addTask {
                    (index, await capture { try await googleNewsStories(query: query, date: date, country: country) })
                }
            }
            var collected: [(Int, Result<[NewsStory], Error>)] = []
            for await result in group { collected.append(result) }
            return collected.sorted { $0.0 < $1.0 }.map(\.1)
        }

        if let firstError = results.compactMap({ result -> Error? in
            if case .failure(let error) = result { return error } else { return nil }
        }).first, results.allSatisfy({ if case .failure = $0 { return true } else { return false } }) {
            throw firstError
        }

        // Take stories from each query in turn so one busy topic doesn't crowd out the rest.
        let lists = results.map { (try? $0.get()) ?? [] }
        var seen = Set<String>()
        var stories: [NewsStory] = []
        for rank in 0..<(lists.map(\.count).max() ?? 0) {
            for list in lists where rank < list.count {
                let story = list[rank]
                let key = story.title.lowercased()
                guard !seen.contains(key) else { continue }
                seen.insert(key)
                stories.append(story)
            }
        }
        AppLogger.general.info("Google News found \(stories.count) stories for \(queries.count) interest searches")
        return stories
    }

    private func googleNewsStories(query: String, date: Date, country: String) async throws -> [NewsStory] {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: date)
        guard let nextDay = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return [] }
        let after = NewsSummary.dayKey(for: dayStart)
        let before = NewsSummary.dayKey(for: nextDay)

        let region = Self.isoCodes[country] ?? "US"
        var components = URLComponents(string: "https://news.google.com/rss/search")!
        components.queryItems = [
            URLQueryItem(name: "q", value: "\(query) after:\(after) before:\(before)"),
            URLQueryItem(name: "hl", value: "en-\(region)"),
            URLQueryItem(name: "gl", value: region),
            URLQueryItem(name: "ceid", value: "\(region):en")
        ]
        var request = URLRequest(url: components.url!)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 30

        let (data, _) = try await session.data(for: request)
        // Reports of an evening event often appear overnight, so allow until midday next day.
        let latest = nextDay.addingTimeInterval(12 * 60 * 60)
        let items = GoogleNewsRSSParser.parse(data).filter { item in
            guard let published = item.published else { return true }
            return published >= dayStart.addingTimeInterval(-6 * 60 * 60) && published < latest
        }
        return items.prefix(Self.maxStoriesPerInterest).map { item in
            NewsStory(title: item.title, url: item.url, outlet: item.outlet, isLocal: true, matchesInterest: true)
        }
    }

    // MARK: - GDELT (country news)

    private func gdeltStories(for date: Date, country: String) async throws -> [NewsStory] {
        guard let code = Self.fipsCodes[country] else { return [] }
        let day = NewsSummary.dayKey(for: date).replacingOccurrences(of: "-", with: "")

        var components = URLComponents(string: "https://api.gdeltproject.org/api/v2/doc/doc")!
        components.queryItems = [
            URLQueryItem(name: "query", value: "sourcecountry:\(code)"),
            URLQueryItem(name: "mode", value: "artlist"),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "maxrecords", value: "75"),
            URLQueryItem(name: "sort", value: "hybridrel"),
            URLQueryItem(name: "startdatetime", value: "\(day)000000"),
            URLQueryItem(name: "enddatetime", value: "\(day)235959")
        ]
        var request = URLRequest(url: components.url!)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 30

        // GDELT allows one request every 5 seconds and replies with plain text when
        // exceeded. It often refuses the first few requests, so try several times.
        let attempts = 4
        for attempt in 0..<attempts {
            let (data, _) = try await session.data(for: request)
            if let response = try? JSONDecoder().decode(GDELTResponse.self, from: data) {
                var seen = Set<String>()
                return (response.articles ?? []).compactMap { article in
                    let title = article.title.trimmingCharacters(in: .whitespacesAndNewlines)
                    let key = title.lowercased()
                    guard !title.isEmpty, !seen.contains(key), let url = URL(string: article.url) else { return nil }
                    seen.insert(key)
                    return NewsStory(title: title, url: url, outlet: article.domain, isLocal: true)
                }
            }
            if attempt < attempts - 1 {
                try await Task.sleep(nanoseconds: 7_000_000_000)
            }
        }
        AppLogger.general.error("GDELT returned no usable data for \(day)")
        return []
    }

    // MARK: - Wikipedia Current events (world news)

    private func wikipediaStories(for date: Date) async throws -> [NewsStory] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy_MMMM_d"
        let page = "Portal:Current_events/\(formatter.string(from: date))"

        var components = URLComponents(string: "https://en.wikipedia.org/w/api.php")!
        components.queryItems = [
            URLQueryItem(name: "action", value: "parse"),
            URLQueryItem(name: "page", value: page),
            URLQueryItem(name: "prop", value: "wikitext"),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "formatversion", value: "2"),
            URLQueryItem(name: "redirects", value: "1")
        ]
        var request = URLRequest(url: components.url!)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 30

        let (data, _) = try await session.data(for: request)
        guard let wikitext = try? JSONDecoder().decode(WikiParseResponse.self, from: data).parse?.wikitext else {
            return [] // No page for this day
        }
        return Self.parseCurrentEvents(wikitext)
    }

    /// Turns Current events wikitext into stories. Each bullet that cites an article becomes
    /// one story, prefixed with its parent topic (e.g. "Russian invasion of Ukraine: …").
    static func parseCurrentEvents(_ wikitext: String) -> [NewsStory] {
        let citation = try! NSRegularExpression(pattern: #"\[(https?://[^\s\]]+)\s*([^\]]*)\]"#)
        var stories: [NewsStory] = []
        var topic = ""

        for rawLine in wikitext.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard line.hasPrefix("*") else {
                if !line.isEmpty { topic = "" } // new category heading
                continue
            }
            let depth = line.prefix { $0 == "*" }.count
            let body = String(line.dropFirst(depth))
            let range = NSRange(body.startIndex..., in: body)
            let matches = citation.matches(in: body, range: range)

            guard let first = matches.first,
                  let urlRange = Range(first.range(at: 1), in: body),
                  let url = URL(string: String(body[urlRange])) else {
                if depth == 1 { topic = plainText(body) }
                continue
            }

            var outlet = ""
            if let outletRange = Range(first.range(at: 2), in: body) {
                outlet = plainText(String(body[outletRange]))
                    .trimmingCharacters(in: CharacterSet(charactersIn: "() "))
            }
            if outlet.isEmpty { outlet = url.host ?? "" }

            let text = plainText(citation.stringByReplacingMatches(in: body, range: range, withTemplate: ""))
            guard !text.isEmpty else { continue }
            let title = (depth > 1 && !topic.isEmpty) ? "\(topic): \(text)" : text
            if depth == 1 { topic = "" }
            stories.append(NewsStory(title: title, url: url, outlet: outlet, isLocal: false))
        }
        return stories
    }

    /// Strips common wiki markup: links, bold/italic, templates, refs and comments.
    private static func plainText(_ text: String) -> String {
        var s = text
        let replacements: [(String, String)] = [
            (#"<!--.*?-->"#, ""),
            (#"<ref[^>]*>.*?</ref>"#, ""),
            (#"<[^>]+>"#, ""),
            (#"\{\{[^{}]*\}\}"#, ""),
            (#"\[\[(?:[^|\]]*\|)?([^\]]+)\]\]"#, "$1"),
            (#"'{2,}"#, ""),
            (#"\s+"#, " ")
        ]
        for (pattern, template) in replacements {
            s = s.replacingOccurrences(of: pattern, with: template, options: .regularExpression)
        }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Country codes (FIPS 10-4, as used by GDELT)

    static let fipsCodes: [String: String] = [
        "United States": "US", "United Kingdom": "UK", "Canada": "CA", "Australia": "AS",
        "Germany": "GM", "France": "FR", "Italy": "IT", "Spain": "SP", "Netherlands": "NL",
        "Belgium": "BE", "Switzerland": "SZ", "Sweden": "SW", "Norway": "NO", "Denmark": "DA",
        "Finland": "FI", "Ireland": "EI", "Austria": "AU", "Portugal": "PO", "Greece": "GR",
        "Poland": "PL", "Czech Republic": "EZ", "Hungary": "HU", "Japan": "JA", "China": "CH",
        "South Korea": "KS", "India": "IN", "Singapore": "SN", "Thailand": "TH", "Brazil": "BR",
        "Mexico": "MX", "Argentina": "AR", "Chile": "CI", "New Zealand": "NZ",
        "South Africa": "SF", "Israel": "IS", "Turkey": "TU", "United Arab Emirates": "AE",
        "Saudi Arabia": "SA", "Egypt": "EG", "Nigeria": "NI", "Kenya": "KE"
    ]

    // MARK: - Country codes (ISO 3166, as used by Google News editions)

    static let isoCodes: [String: String] = [
        "United States": "US", "United Kingdom": "GB", "Canada": "CA", "Australia": "AU",
        "Germany": "DE", "France": "FR", "Italy": "IT", "Spain": "ES", "Netherlands": "NL",
        "Belgium": "BE", "Switzerland": "CH", "Sweden": "SE", "Norway": "NO", "Denmark": "DK",
        "Finland": "FI", "Ireland": "IE", "Austria": "AT", "Portugal": "PT", "Greece": "GR",
        "Poland": "PL", "Czech Republic": "CZ", "Hungary": "HU", "Japan": "JP", "China": "CN",
        "South Korea": "KR", "India": "IN", "Singapore": "SG", "Thailand": "TH", "Brazil": "BR",
        "Mexico": "MX", "Argentina": "AR", "Chile": "CL", "New Zealand": "NZ",
        "South Africa": "ZA", "Israel": "IL", "Turkey": "TR", "United Arab Emirates": "AE",
        "Saudi Arabia": "SA", "Egypt": "EG", "Nigeria": "NG", "Kenya": "KE"
    ]
}

// MARK: - Google News RSS

/// Reads the items of a Google News RSS feed.
final class GoogleNewsRSSParser: NSObject, XMLParserDelegate {
    struct Item {
        let title: String
        let url: URL
        let outlet: String
        let published: Date?
    }

    private var items: [Item] = []
    private var current: [String: String]?
    private var text = ""

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return formatter
    }()

    static func parse(_ data: Data) -> [Item] {
        let delegate = GoogleNewsRSSParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.items
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        if elementName == "item" { current = [:] }
        text = ""
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        text += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        text = ""
        guard current != nil else { return }
        switch elementName {
        case "title", "link", "pubDate", "source":
            current?[elementName] = value
        case "item":
            defer { current = nil }
            guard let fields = current,
                  var title = fields["title"], !title.isEmpty,
                  let link = fields["link"], let url = URL(string: link) else { return }
            let outlet = fields["source"] ?? ""
            // Titles end with " - Outlet"; the outlet is shown separately.
            if !outlet.isEmpty, title.hasSuffix(" - \(outlet)") {
                title = String(title.dropLast(outlet.count + 3))
            }
            items.append(Item(
                title: title,
                url: url,
                outlet: outlet.isEmpty ? (url.host ?? "") : outlet,
                published: fields["pubDate"].flatMap { Self.dateFormatter.date(from: $0) }
            ))
        default:
            break
        }
    }
}

// MARK: - Response Models

private struct GDELTResponse: Decodable {
    struct Article: Decodable {
        let url: String
        let title: String
        let domain: String
    }
    let articles: [Article]?
}

private struct WikiParseResponse: Decodable {
    struct Parse: Decodable { let wikitext: String? }
    let parse: Parse?
}

private func capture<T>(_ body: () async throws -> T) async -> Result<T, Error> {
    do { return .success(try await body()) } catch { return .failure(error) }
}
