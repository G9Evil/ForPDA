//
//  NetworkModels.swift
//  4PDA_iOS_Native
//
//  Модели для сетевых данных (новости с сайта, темы форума)
//

import Foundation

// MARK: - Новость (статья) из ленты 4PDA
struct NewsItem: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let url: String
    let summary: String          // очищенный текст анонса
    let rawDescription: String   // HTML-описание как есть
    let imageURL: String?        // главное изображение
    let author: String?
    let category: String?
    let tags: [String]
    let pubDate: Date?
    let commentsURL: String?     // ссылка на комментарии в мобильной версии

    var timeAgoText: String {
        guard let date = pubDate else { return "" }
        let interval = Date().timeIntervalSince(date)
        let minutes = Int(interval / 60)
        if minutes < 1 { return "только что" }
        if minutes < 60 { return "\(minutes) \(plural(minutes, "минуту", "минуты", "минут")) назад" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours) \(plural(hours, "час", "часа", "часов")) назад" }
        let days = hours / 24
        if days < 30 { return "\(days) \(plural(days, "день", "дня", "дней")) назад" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: date)
    }

    private func plural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        let mod10 = n % 10, mod100 = n % 100
        if mod10 == 1 && mod100 != 11 { return one }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return few }
        return many
    }
}

// MARK: - Тема форума из RSS/LITE API
struct ForumTopicFeed: Identifiable, Codable {
    let id: String
    let title: String
    let url: String
    let summary: String
    let imageURL: String?
    let pubDate: Date?
    let category: String?
}

// MARK: - Ответ мобильной версии форума (index.php?act=Reg&code=main)
struct MobileForumSection: Decodable {
    struct Item: Decodable {
        let id: String
        let name: String
        let description: String?
        let topics_count: Int?
        let posts_count: Int?
    }
    let id: String
    let name: String
    let items: [Item]?
}
