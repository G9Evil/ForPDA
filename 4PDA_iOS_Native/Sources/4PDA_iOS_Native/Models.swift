//
//  Models.swift
//  4PDA_iOS_Native
//
//  Модели данных для 4PDA
//

import Foundation

// MARK: - Пользователь
struct User: Codable, Identifiable {
    let id: Int
    let username: String
    let avatarURL: String?
    let reputation: Int
    let postsCount: Int
    let registrationDate: Date
    let isOnline: Bool
    let rank: String?
}

// MARK: - Тема форума
struct ForumTopic: Codable, Identifiable {
    let id: Int
    let title: String
    let author: User
    let category: String
    let postsCount: Int
    let viewsCount: Int
    let lastPostDate: Date
    let lastPostAuthor: User?
    let isPinned: Bool
    let isClosed: Bool
    let hasNewPosts: Bool
}

// MARK: - Пост/Сообщение
struct Post: Codable, Identifiable {
    let id: Int
    let topicId: Int
    let author: User
    let content: String
    let createDate: Date
    let editDate: Date?
    let likesCount: Int
    let isLikedByCurrentUser: Bool
    let signature: String?
    let attachments: [Attachment]?
}

// MARK: - Вложение
struct Attachment: Codable, Identifiable {
    let id: Int
    let filename: String
    let url: String
    let type: String
    let size: Int64
}

// MARK: - Личное сообщение (QMS)
struct PrivateMessage: Codable, Identifiable {
    let id: Int
    let from: User
    let to: User
    let subject: String
    let content: String
    let createDate: Date
    let isRead: Bool
    let isDeleted: Bool
}

// MARK: - Диалог QMS
struct QMSDialog: Codable, Identifiable {
    let id: Int
    let participant: User
    let lastMessage: PrivateMessage
    let unreadCount: Int
    let messagesCount: Int
}

// MARK: - Уведомление
struct Notification: Codable, Identifiable {
    let id: Int
    let type: NotificationType
    let title: String
    let message: String
    let createDate: Date
    let isRead: Bool
    let relatedTopicId: Int?
    let relatedPostId: Int?
    let relatedUserId: Int?
}

enum NotificationType: String, Codable {
    case newReply = "new_reply"
    case mention = "mention"
    case quote = "quote"
    case privateMessage = "private_message"
    case reputation = "reputation"
    case news = "news"
}

// MARK: - Статья
struct Article: Codable, Identifiable {
    let id: Int
    let title: String
    let summary: String
    let content: String
    let author: User
    let createDate: Date
    let commentsCount: Int
    let viewsCount: Int
    let likesCount: Int
    let imageURL: String?
    let category: String
    let tags: [String]
}

// MARK: - Комментарий
struct Comment: Codable, Identifiable {
    let id: Int
    let articleId: Int
    let author: User
    let content: String
    let createDate: Date
    let likesCount: Int
    let parentCommentId: Int?
}

// MARK: - Категория форума
struct ForumCategory: Codable, Identifiable {
    let id: Int
    let name: String
    let description: String
    let icon: String?
    let subcategories: [ForumCategory]?
    let topics: [ForumTopic]?
}

// MARK: - Поиск
struct SearchResult: Identifiable {
    let id: String
    let type: SearchItemType
    let topic: ForumTopic?
    let post: Post?
    let article: Article?
    let user: User?
    let relevance: Double
}

enum SearchItemType {
    case topic
    case post
    case article
    case user
}

// MARK: - Настройки пользователя
struct UserSettings: Codable {
    var theme: AppTheme
    var fontSize: FontSize
    var notificationsEnabled: Bool
    var pushNotificationsEnabled: Bool
    var showAvatars: Bool
    var showSignatures: Bool
    var autoPlayVideos: Bool
    var cellularDataMode: CellularDataMode
    
    enum AppTheme: String, Codable, CaseIterable {
        case system = "system"
        case light = "light"
        case dark = "dark"
    }
    
    enum FontSize: String, Codable, CaseIterable {
        case small = "small"
        case medium = "medium"
        case large = "large"
        case extraLarge = "extra_large"
    }
    
    enum CellularDataMode: String, Codable, CaseIterable {
        case always = "always"
        case wifiOnly = "wifi_only"
        case ask = "ask"
    }
}

// MARK: - Ответ API
struct APIResponse<T: Codable>: Codable {
    let success: Bool
    let data: T?
    let error: APIError?
    let pagination: Pagination?
}

struct APIError: Codable {
    let code: Int
    let message: String
}

struct Pagination: Codable {
    let currentPage: Int
    let totalPages: Int
    let totalItems: Int
    let itemsPerPage: Int
}
