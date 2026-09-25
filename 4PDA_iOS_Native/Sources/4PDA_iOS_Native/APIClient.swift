//
//  APIClient.swift
//  4PDA_iOS_Native
//
//  Сетевой слой: новости с сайта (RSS), темы форума, загрузка изображений
//

import Foundation
import Combine

final class APIClient: ObservableObject {
    static let shared = APIClient()

    // MARK: - Эндпоинты 4PDA
    enum Endpoint {
        static let newsFeedURLs: [String] = [
            "https://i.4pda.to/rss/",                          // основная лента новостей
            "https://m.4pda.to/rss/",                          // зеркало мобильной версии
            "https://4pda.to/feed/?type=rss&query%5Btitle_only%5D=1"
        ]
        static let forumTopicsFeedURLs: [String] = [
            "https://i.4pda.to/rss/?f=306",                    // «Конференция» (новости форума)
            "https://m.4pda.to/rss/"
        ]
        static func articleComments(mobileLink: String) -> String { mobileLink }
        static func topicWeb(id: Int) -> String { "https://4pda.to/forum/index.php?showtopic=\(id)" }
    }

    static let userAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) " +
        "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1 ForPDA-iOS/1.0"

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 60
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.httpAdditionalHeaders = ["User-Agent": APIClient.userAgent]
        return URLSession(configuration: config)
    }()

    private let decoder = RSSDateFormatter.shared

    // MARK: - Новости (главная лента)

    /// Загружает новости с сайта 4PDA. Пробует несколько зеркал подряд.
    func fetchNews(limit: Int = 60) async throws -> [NewsItem] {
        var lastError: Error? = nil
        for urlString in Endpoint.newsFeedURLs {
            guard let url = URL(string: urlString) else { continue }
            do {
                let data = try await fetchData(from: url)
                let (_, parsed) = try RSSParser.parse(data)
                let news = parsed.prefix(limit).compactMap(Self.makeNewsItem(from:))
                if !news.isEmpty { return news }
                lastError = RSSParserError.invalidFeed
            } catch {
                lastError = error
                continue
            }
        }
        throw lastError ?? URLError(.cannotLoadFromNetwork)
    }

    /// Лента тем форума из RSS (используется на вкладке «Форум»)
    func fetchForumTopics(limit: Int = 50) async throws -> [ForumTopicFeed] {
        var lastError: Error? = nil
        for urlString in Endpoint.forumTopicsFeedURLs {
            guard let url = URL(string: urlString) else { continue }
            do {
                let data = try await fetchData(from: url)
                let (_, parsed) = try RSSParser.parse(data)
                let topics = parsed.prefix(limit).map { item -> ForumTopicFeed in
                    ForumTopicFeed(
                        id: item.guid.isEmpty ? item.link : item.guid,
                        title: HTMLUtils.decodeEntities(item.title),
                        url: item.link,
                        summary: HTMLUtils.stripTags(item.description),
                        imageURL: Self.extractImage(item),
                        pubDate: decoder.date(from: item.pubDate),
                        category: item.categories.first
                    )
                }
                if !topics.isEmpty { return topics }
                lastError = RSSParserError.invalidFeed
            } catch {
                lastError = error
                continue
            }
        }
        throw lastError ?? URLError(.cannotLoadFromNetwork)
    }

    private func fetchData(from url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse,
           !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        return data
    }

    // MARK: - Маппинг RSS -> NewsItem

    static func makeNewsItem(from item: ParsedRSSItem) -> NewsItem? {
        guard !item.title.isEmpty, !item.link.isEmpty else { return nil }

        let image = extractImage(item)
        let plain = HTMLUtils.stripTags(item.description)

        // Удаляем из описания дубли заголовка и подпись "Читать далее..."
        var summary = plain
        if summary.hasPrefix(item.title) {
            summary = String(summary.dropFirst(item.title.count))
                .trimmingCharacters(in: CharacterSet(charactersIn: " –—-.\n"))
        }
        if let r = try? NSRegularExpression(
            pattern: "(Читать полностью|Читать далее|Подробнее)\\.\\.\\..*$",
            options: [.caseInsensitive, .dotMatchesLineSeparators]) {
            summary = r.stringByReplacingMatches(
                in: summary, options: [],
                range: NSRange(summary.startIndex..., in: summary), withTemplate: "")
        }

        // Ссылка на комментарии в мобильной версии: m.4pda.to/link/…#comments
        var commentsURL: String? = nil
        if let linkURL = URL(string: item.link) {
            commentsURL = "https://m.4pda.to\(linkURL.path)#comments"
        }

        return NewsItem(
            id: item.guid.isEmpty ? item.link : item.guid,
            title: HTMLUtils.decodeEntities(item.title),
            url: item.link,
            summary: summary,
            rawDescription: item.description,
            imageURL: image,
            author: item.author.isEmpty ? nil : item.author,
            category: item.categories.first,
            tags: Array(item.categories.dropFirst()),
            pubDate: RSSDateFormatter.shared.date(from: item.pubDate),
            commentsURL: commentsURL
        )
    }

    static func extractImage(_ item: ParsedRSSItem) -> String? {
        if let e = item.enclosureURL, !e.isEmpty { return normalized(e) }
        if let t = item.mediaThumbnail, !t.isEmpty { return normalized(t) }
        if let c = item.mediaContent, !c.isEmpty { return normalized(c) }
        if let img = HTMLUtils.firstImageURL(in: item.description) { return normalized(img) }
        return nil
    }

    static func normalized(_ url: String) -> String {
        var u = url.trimmingCharacters(in: .whitespacesAndNewlines)
        if u.hasPrefix("//") { u = "https:" + u }
        return u
    }
}

// MARK: - Форматирование дат RSS

final class RSSDateFormatter {
    static let shared = RSSDateFormatter()

    private let rfc822: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        return f
    }()

    private let rfc822Short: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss"
        return f
    }()

    private let iso8601: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private let iso8601Plain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    func date(from string: String) -> Date? {
        let s = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        return rfc822.date(from: s)
            ?? iso8601.date(from: s)
            ?? iso8601Plain.date(from: s)
            ?? rfc822Short.date(from: s)
    }
}

// MARK: - Загрузка изображений с кэшем

final class ImageLoader: ObservableObject {
    static let shared = ImageLoader()

    private let cache = NSCache<NSString, NSData>()
    private var tasks: [String: Task<Data, Error>] = [:]
    private let session = URLSession(configuration: .default)

    func image(for urlString: String) async -> Data? {
        let key = urlString as NSString
        if let cached = cache.object(forKey: key) {
            return cached as Data
        }
        if let task = tasks[urlString] {
            return try? await task.value
        }

        let task = Task<Data, Error> {
            guard let url = URL(string: urlString) else {
                throw URLError(.badURL)
            }
            let (data, _) = try await session.data(from: url)
            return data
        }
        tasks[urlString] = task
        defer { tasks[urlString] = nil }

        do {
            let data = try await task.value
            cache.setObject(data as NSData, forKey: key)
            return data
        } catch {
            return nil
        }
    }
}

// MARK: - Кроссплатформенный мост для изображений

#if canImport(UIKit)
import UIKit
typealias PlatformImage = UIImage
#else
import AppKit
typealias PlatformImage = NSImage

extension NSImage {
    convenience init?(data: Data) {
        self.init(data: data)
    }
}
#endif

// MARK: - AsyncImage с плейсхолдером и кэшем

#if canImport(UIKit)
import UIKit
#endif

struct CachedAsyncImage: View {
    let url: String?
    var contentMode: ContentMode = .aspectFill
    var height: CGFloat? = nil

    @State private var image: PlatformImage?
    @State private var isLoading = false
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                #if canImport(UIKit)
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                #else
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                #endif
            } else if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else {
                placeholder
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .task(id: url) {
            failed = false
            image = nil
            guard let url, !url.isEmpty else { return }
            isLoading = true
            let loaded = await ImageLoader.shared.image(for: url)
            isLoading = false
            if let loaded, let loadedImage = PlatformImage(data: loaded) {
                image = loadedImage
            } else {
                failed = true
            }
        }
    }

    private var placeholder: some View {
        ZStack {
            #if canImport(UIKit)
            LinearGradient(
                colors: [Color(.secondarySystemBackground), Color(.systemGroupedBackground)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            #else
            LinearGradient(
                colors: [Color.gray.opacity(0.15), Color.gray.opacity(0.08)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            #endif
            Image(systemName: failed ? "photo" : "newspaper")
                .font(.system(size: 28, weight: .semibold))
                .foregroundColor(.secondary.opacity(0.6))
        }
    }
}
