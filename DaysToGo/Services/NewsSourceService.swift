//
//  NewsSourceService.swift
//  DaysToGo
//
//  Finds real news stories published on a given day:
//  - GDELT (api.gdeltproject.org): headlines from outlets in the user's country (2017 onwards)
//  - Wikipedia "Portal:Current events/<date>": curated world news with links to articles
//  Both are free and need no API key.
//

import Foundation
import DaysToGoKit

/// A raw news story before summarising.
struct NewsStory: Hashable {
    let title: String
    let url: URL
    let outlet: String
    let isLocal: Bool
}

struct NewsSourceService {
    private let session: URLSession
    private static let userAgent = "DaysToGo/1.0 (iOS)"

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Stories from the user's country followed by world stories for the day.
    /// Throws only if both sources fail (e.g. offline).
    func stories(for date: Date, country: String) async throws -> (local: [NewsStory], world: [NewsStory]) {
        async let localResult = capture { try await gdeltStories(for: date, country: country) }
        async let worldResult = capture { try await wikipediaStories(for: date) }
        let (local, world) = await (localResult, worldResult)

        if case .failure(let error) = local, case .failure = world {
            throw error
        }
        return ((try? local.get()) ?? [], (try? world.get()) ?? [])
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

        // GDELT allows one request every 5 seconds and replies with plain text when exceeded.
        for attempt in 0..<2 {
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
            if attempt == 0 {
                try await Task.sleep(nanoseconds: 6_000_000_000)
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
