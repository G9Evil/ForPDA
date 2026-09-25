//
//  RSSParser.swift
//  4PDA_iOS_Native
//
//  Быстрый потоковый парсер RSS 2.0 (без зависимостей)
//

import Foundation

struct ParsedRSSItem {
    var title: String = ""
    var link: String = ""
    var guid: String = ""
    var description: String = ""
    var pubDate: String = ""
    var author: String = ""
    var categories: [String] = []
    var enclosureURL: String? = nil
    var mediaThumbnail: String? = nil
    var mediaContent: String? = nil
}

enum RSSParserError: Error, LocalizedError {
    case invalidFeed

    var errorDescription: String? {
        switch self {
        case .invalidFeed: return "Не удалось разобрать ленту новостей"
        }
    }
}

final class RSSParser: NSObject, XMLParserDelegate {
    private(set) var items: [ParsedRSSItem] = []
    private var channelTitle: String = ""

    private var currentItem: ParsedRSSItem?
    private var currentText = ""
    // Путь из открытых тегов, например ["rss","channel","item","title"]
    private var path: [String] = []

    static func parse(_ data: Data) throws -> (channel: String, items: [ParsedRSSItem]) {
        let parser = RSSParser()
        let xml = XMLParser(data: data)
        xml.shouldProcessNamespaces = false
        xml.delegate = parser
        guard xml.parse() else {
            throw RSSParserError.invalidFeed
        }
        return (parser.channelTitle, parser.items)
    }

    // MARK: - XMLParserDelegate

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        path.append(elementName)
        currentText = ""

        switch elementName {
        case "item":
            currentItem = ParsedRSSItem()
        case "enclosure":
            if var item = currentItem, let url = attributeDict["url"] {
                item.enclosureURL = url
                currentItem = item
            }
        case "media:thumbnail", "thumbnail":
            if var item = currentItem, let url = attributeDict["url"] {
                item.mediaThumbnail = url
                currentItem = item
            }
        case "media:content", "content":
            if var item = currentItem, let url = attributeDict["url"],
               path.count >= 2, path[path.count - 2] == "item" {
                item.mediaContent = url
                currentItem = item
            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        if let text = String(data: CDATABlock, encoding: .utf8) {
            currentText += text
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        let insideItem = path.contains("item")

        if insideItem {
            switch elementName {
            case "title":      currentItem?.title = trimmed
            case "link":       currentItem?.link = trimmed
            case "guid":       currentItem?.guid = trimmed
            case "description", "encoded":
                if currentItem != nil {
                    currentItem?.description += trimmed
                }
            case "pubDate", "date": currentItem?.pubDate = trimmed
            case "author", "name":
                if !trimmed.isEmpty { currentItem?.author = trimmed }
            case "category":
                if !trimmed.isEmpty { currentItem?.categories.append(trimmed) }
            case "item":
                if let item = currentItem { items.append(item) }
                currentItem = nil
            default: break
            }
        } else if elementName == "title" && path.contains("channel") {
            channelTitle = trimmed
        }

        currentText = ""
        if !path.isEmpty { path.removeLast() }
    }
}

// MARK: - HTML-утилиты для описаний 4PDA

enum HTMLUtils {
    /// Извлекает первое <img src="..."> из HTML
    static func firstImageURL(in html: String) -> String? {
        guard let regex = try? NSRegularExpression(
            pattern: "<img[^>]+src=[\"']([^\"']+)[\"']",
            options: [.caseInsensitive]
        ) else { return nil }
        let range = NSRange(html.startIndex..., in: html)
        guard let match = regex.firstMatch(in: html, options: [], range: range),
              let urlRange = Range(match.range(at: 1), in: html) else { return nil }
        var url = String(html[urlRange])
        if url.hasPrefix("//") { url = "https:" + url }
        return url
    }

    /// Удаляет все теги, раскрывает сущности, схлопывает пробелы
    static func stripTags(_ html: String) -> String {
        var text = html
        // блоки, которые выбрасываем целиком
        for tag in ["script", "style"] {
            if let regex = try? NSRegularExpression(
                pattern: "<\(tag)[\\s\\S]*?</\(tag)>", options: [.caseInsensitive]) {
                text = regex.stringByReplacingMatches(
                    in: text, options: [],
                    range: NSRange(text.startIndex..., in: text), withTemplate: "")
            }
        }
        text = text.replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: .regularExpression)
        text = text.replacingOccurrences(of: "</p>", with: "\n", options: .caseInsensitive)
        text = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        text = decodeEntities(text)
        text = text.replacingOccurrences(
            of: "[ \\t]+", with: " ", options: .regularExpression)
        text = text.replacingOccurrences(
            of: "\\n{3,}", with: "\n\n", options: .regularExpression)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func decodeEntities(_ text: String) -> String {
        var result = text
        let named: [(String, String)] = [
            ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"),
            ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'"),
            ("&nbsp;", " "), ("&mdash;", "—"), ("&ndash;", "–"),
            ("&laquo;", "«"), ("&raquo;", "»"), ("&hellip;", "…"),
            ("&deg;", "°"), ("&trade;", "™"), ("&copy;", "©")
        ]
        for (entity, value) in named {
            result = result.replacingOccurrences(of: entity, with: value)
        }
        // числовые сущности &#123; / &#x1F6;
        if let regex = try? NSRegularExpression(pattern: "&#(x?)([0-9A-Fa-f]+);") {
            let ns = result as NSString
            var replacements: [(NSRange, String)] = []
            regex.enumerateMatches(in: result, options: [],
                                   range: NSRange(location: 0, length: ns.length)) { match, _, _ in
                guard let match else { return }
                let hex = match.range(at: 1).location != NSNotFound
                let codeStr = ns.substring(with: match.range(at: 2))
                if let code = Int(codeStr, radix: hex ? 16 : 10),
                   let scalar = Unicode.Scalar(code) {
                    replacements.append((match.range, String(scalar)))
                }
            }
            for (range, value) in replacements.reversed() {
                result = ns.replacingCharacters(in: range, with: value)
            }
        }
        return result
    }
}
