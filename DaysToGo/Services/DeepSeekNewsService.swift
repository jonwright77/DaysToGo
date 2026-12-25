//
//  DeepSeekNewsService.swift
//  DaysToGo
//
//  Summarises the news on a given day using the DeepSeek chat API, prioritising
//  the user's country. Summaries are stored on device so each day is only
//  generated once unless the user forces a refresh.
//

import Foundation
import DaysToGoKit

// MARK: - Errors

enum DeepSeekError: LocalizedError {
    case missingAPIKey
    case invalidAPIKey
    case insufficientBalance
    case rateLimited
    case serverError(Int)
    case emptyResponse
    case futureDate
    case noStories

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Add your DeepSeek API key in Settings → DeepSeek to see the news for this day."
        case .invalidAPIKey:
            return "DeepSeek rejected the API key. Check it in Settings → DeepSeek."
        case .insufficientBalance:
            return "Your DeepSeek account is out of credit. Top up at platform.deepseek.com."
        case .rateLimited:
            return "DeepSeek is busy right now. Please try again in a moment."
        case .serverError(let code):
            return "DeepSeek returned an error (\(code)). Please try again later."
        case .emptyResponse:
            return "DeepSeek didn't return a summary. Please try again."
        case .futureDate:
            return "News summaries are available once the day has passed."
        case .noStories:
            return "No news stories could be found for this day."
        }
    }
}

// MARK: - Preferences

/// User choices for the news digest, stored in UserDefaults.
enum NewsPreferences {
    static let storyCountKey = "newsStoryCount"
    static let interestsKey = "newsInterests"
    static let defaultStoryCount = 6
    static let storyCountRange = 3...15
    static let maxInterestsLength = 500

    static var storyCount: Int {
        let saved = UserDefaults.standard.object(forKey: storyCountKey) as? Int ?? defaultStoryCount
        return min(max(saved, storyCountRange.lowerBound), storyCountRange.upperBound)
    }

    static var interests: String {
        let raw = UserDefaults.standard.string(forKey: interestsKey) ?? ""
        return String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxInterestsLength))
    }

    /// Distinguishes stored summaries made with different settings, so changing
    /// them produces a fresh digest instead of showing an old one.
    static func cacheVariant(storyCount: Int, interests: String) -> String {
        let normalised = interests.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
        // FNV-1a: stable across launches, unlike Hasher.
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in normalised.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return "n\(storyCount)-\(String(hash, radix: 16))"
    }
}

// MARK: - Cache

/// Stores summaries as JSON in Application Support, keyed by day + country.
actor NewsSummaryCache {
    private let fileURL: URL
    private var entries: [String: NewsSummary]?

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            self.fileURL = dir.appendingPathComponent("NewsSummaries-v2.json")
        }
    }

    static func key(day: String, country: String, variant: String) -> String {
        "\(day)|\(country.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())|\(variant)"
    }

    func get(day: String, country: String, variant: String) -> NewsSummary? {
        load()[Self.key(day: day, country: country, variant: variant)]
    }

    func set(_ summary: NewsSummary, variant: String) {
        var all = load()
        all[Self.key(day: summary.day, country: summary.country, variant: variant)] = summary
        entries = all
        save(all)
    }

    var count: Int { load().count }

    func removeAll() {
        entries = [:]
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func load() -> [String: NewsSummary] {
        if let entries { return entries }
        let loaded = (try? Data(contentsOf: fileURL))
            .flatMap { try? JSONDecoder().decode([String: NewsSummary].self, from: $0) } ?? [:]
        entries = loaded
        return loaded
    }

    private func save(_ all: [String: NewsSummary]) {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(all).write(to: fileURL, options: .atomic)
        } catch {
            AppLogger.general.error("Failed to save news summaries: \(error.localizedDescription)")
        }
    }
}

// MARK: - Service

final class DeepSeekNewsService: NewsSummaryFetching {
    static let model = "deepseek-chat"
    private static let endpoint = URL(string: "https://api.deepseek.com/chat/completions")!
    private static let maxLocalStories = 60
    private static let maxWorldStories = 40

    let cache: NewsSummaryCache
    private let session: URLSession
    private let sourceService: NewsSourceService
    private let apiKeyProvider: () -> String?
    private let preferencesProvider: () -> (storyCount: Int, interests: String)

    init(
        cache: NewsSummaryCache = NewsSummaryCache(),
        session: URLSession = .shared,
        sourceService: NewsSourceService = NewsSourceService(),
        apiKeyProvider: @escaping () -> String? = { DeepSeekKeyStore.apiKey },
        preferencesProvider: @escaping () -> (storyCount: Int, interests: String) = {
            (NewsPreferences.storyCount, NewsPreferences.interests)
        }
    ) {
        self.cache = cache
        self.session = session
        self.sourceService = sourceService
        self.apiKeyProvider = apiKeyProvider
        self.preferencesProvider = preferencesProvider
    }

    var isConfigured: Bool { apiKeyProvider() != nil }

    func cachedSummary(for date: Date, country: String) async -> NewsSummary? {
        let prefs = preferencesProvider()
        let variant = NewsPreferences.cacheVariant(storyCount: prefs.storyCount, interests: prefs.interests)
        return await cache.get(day: NewsSummary.dayKey(for: date), country: country, variant: variant)
    }

    func summary(for date: Date, country: String, forceRefresh: Bool) async throws -> NewsSummary {
        let day = NewsSummary.dayKey(for: date)
        let prefs = preferencesProvider()
        let variant = NewsPreferences.cacheVariant(storyCount: prefs.storyCount, interests: prefs.interests)
        if !forceRefresh, let cached = await cache.get(day: day, country: country, variant: variant) {
            return cached
        }
        guard Calendar.current.startOfDay(for: date) < Calendar.current.startOfDay(for: Date()) else {
            throw DeepSeekError.futureDate
        }
        guard let apiKey = apiKeyProvider() else { throw DeepSeekError.missingAPIKey }

        // 1. Find real stories from that day.
        let found: (local: [NewsStory], world: [NewsStory])
        do {
            found = try await sourceService.stories(for: date, country: country)
        } catch {
            AppLogger.general.error("News search failed: \(error.localizedDescription)")
            throw AppError.networkUnavailable
        }
        let stories = Array(found.local.prefix(Self.maxLocalStories)) + Array(found.world.prefix(Self.maxWorldStories))
        guard !stories.isEmpty else { throw DeepSeekError.noStories }

        let sources = stories.enumerated().map { index, story in
            NewsSummary.Source(id: index + 1, title: story.title, url: story.url, outlet: story.outlet, isLocal: story.isLocal)
        }

        // 2. Ask DeepSeek to summarise only those stories.
        let reply = try await requestSummary(
            date: date,
            country: country,
            sources: sources,
            storyCount: prefs.storyCount,
            interests: prefs.interests,
            apiKey: apiKey
        )
        let validIDs = Set(sources.map(\.id))
        let items = reply.items.compactMap { item -> NewsSummary.Item? in
            let headline = item.headline.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !headline.isEmpty else { return nil }
            return NewsSummary.Item(
                headline: headline,
                summary: item.summary.trimmingCharacters(in: .whitespacesAndNewlines),
                isLocal: item.scope == "local",
                sourceIDs: (item.sources ?? []).filter { validIDs.contains($0) }
            )
        }
        guard !items.isEmpty else { throw DeepSeekError.emptyResponse }

        // Keep only the sources actually cited, to keep storage small.
        let cited = Set(items.flatMap(\.sourceIDs))
        let summary = NewsSummary(
            day: day,
            country: country,
            items: items,
            sources: sources.filter { cited.contains($0.id) },
            note: reply.note?.isEmpty == false ? reply.note : nil,
            model: Self.model
        )
        await cache.set(summary, variant: variant)
        AppLogger.general.info("Generated news summary for \(day) from \(found.local.count) local and \(found.world.count) world stories")
        return summary
    }

    // MARK: Request

    private func requestSummary(
        date: Date,
        country: String,
        sources: [NewsSummary.Source],
        storyCount: Int,
        interests: String,
        apiKey: String
    ) async throws -> SummaryReply {
        var request = URLRequest(url: Self.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(ChatRequest(
            model: Self.model,
            messages: [
                .init(role: "system", content: Self.systemPrompt),
                .init(role: "user", content: Self.userPrompt(
                    date: date,
                    country: country,
                    sources: sources,
                    storyCount: storyCount,
                    interests: interests
                ))
            ],
            temperature: 0.2,
            max_tokens: max(1500, storyCount * 250),
            stream: false,
            response_format: .init(type: "json_object")
        ))

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            AppLogger.general.error("DeepSeek request failed: \(error.localizedDescription)")
            throw AppError.networkUnavailable
        }

        guard let http = response as? HTTPURLResponse else { throw AppError.networkUnavailable }
        switch http.statusCode {
        case 200: break
        case 401: throw DeepSeekError.invalidAPIKey
        case 402: throw DeepSeekError.insufficientBalance
        case 429: throw DeepSeekError.rateLimited
        default: throw DeepSeekError.serverError(http.statusCode)
        }

        guard let content = try JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
              let json = content.data(using: .utf8),
              let reply = try? JSONDecoder().decode(SummaryReply.self, from: json) else {
            throw DeepSeekError.emptyResponse
        }
        return reply
    }

    /// Checks the key with a request that uses no tokens.
    static func validate(apiKey: String, session: URLSession = .shared) async throws {
        var request = URLRequest(url: URL(string: "https://api.deepseek.com/models")!)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AppError.networkUnavailable }
        switch http.statusCode {
        case 200: return
        case 401: throw DeepSeekError.invalidAPIKey
        default: throw DeepSeekError.serverError(http.statusCode)
        }
    }

    // MARK: Prompts

    private static let systemPrompt = """
    You are a news editor writing a short digest of what was in the news on one day. \
    You are given a numbered list of real headlines published that day. Use ONLY those \
    headlines: do not add facts, numbers, names or events that are not supported by them. \
    Group headlines about the same story together. Write in British English, even when \
    headlines are in another language. Respond with JSON only.
    """

    static func userPrompt(
        date: Date,
        country: String,
        sources: [NewsSummary.Source],
        storyCount: Int = NewsPreferences.defaultStoryCount,
        interests: String = ""
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEEE d MMMM yyyy"
        let dayText = formatter.string(from: date)
        let trimmed = country.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasLocal = sources.contains { $0.isLocal }

        let count = min(max(storyCount, NewsPreferences.storyCountRange.lowerBound), NewsPreferences.storyCountRange.upperBound)
        let localCount = max(1, Int((Double(count) * 0.6).rounded()))
        let worldCount = max(1, count - localCount)

        var focus: String
        if !trimmed.isEmpty && trimmed != "Other" {
            focus = hasLocal
                ? "Write exactly \(count) stories. The reader lives in \(trimmed). Start with about \(localCount) of the biggest stories from \(trimmed) (LOCAL headlines, or WORLD headlines about \(trimmed)), then add about \(worldCount) of the most significant WORLD stories."
                : "Write exactly \(count) stories. The reader lives in \(trimmed). Put any WORLD stories about \(trimmed) first, then the most significant world stories."
        } else {
            focus = "Write exactly \(count) stories, picking the most significant world stories."
        }
        focus += " If there are not enough distinct stories, write fewer rather than padding or splitting one story."

        let cleanInterests = interests
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanInterests.isEmpty {
            focus += "\n\nThe reader's interests: \"\(cleanInterests)\". Give priority to headlines that match these interests and include them where the headlines support it, but still cover the day's most significant news. Never invent stories to fit the interests."
        }

        let list = sources.map { source in
            "[\(source.id)] \(source.isLocal ? "LOCAL" : "WORLD") (\(source.outlet)) \(source.title)"
        }.joined(separator: "\n")

        return """
        Headlines published on \(dayText):
        \(list)

        \(focus) Prefer substantial news (politics, economy, major events, notable culture \
        and sport) over minor local items, adverts or listicles.

        Return JSON in exactly this shape:
        {"items":[{"headline":"short headline","summary":"one or two sentences","scope":"local" or "world","sources":[headline numbers used]}],"note":"optional short note, or empty string"}
        """
    }
}

// MARK: - Reply Model

private struct SummaryReply: Decodable {
    struct Item: Decodable {
        let headline: String
        let summary: String
        let scope: String?
        let sources: [Int]?
    }
    let items: [Item]
    let note: String?
}

// MARK: - API Models

private struct ChatRequest: Encodable {
    struct Message: Encodable {
        let role: String
        let content: String
    }
    let model: String
    let messages: [Message]
    let temperature: Double
    let max_tokens: Int
    let stream: Bool
    let response_format: ResponseFormat

    struct ResponseFormat: Encodable { let type: String }
}

private struct ChatResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable { let content: String? }
        let message: Message
    }
    let choices: [Choice]
}
