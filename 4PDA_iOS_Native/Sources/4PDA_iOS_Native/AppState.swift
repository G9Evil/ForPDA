//
//  AppState.swift
//  4PDA_iOS_Native
//
//  Глобальное состояние приложения
//

import Foundation
import Combine

class AppState: ObservableObject {
    @Published var currentTab: Tab = .news
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var userSettings: UserSettings
    
    // Навигация
    @Published var selectedTopic: ForumTopic?
    @Published var selectedPost: Post?
    @Published var selectedUser: User?
    @Published var selectedArticle: Article?
    
    // Кэш данных
    @Published var cachedCategories: [ForumCategory] = []
    @Published var cachedTopics: [ForumTopic] = []
    @Published var cachedArticles: [Article] = []
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        self.userSettings = UserSettings(
            theme: .system,
            fontSize: .medium,
            notificationsEnabled: true,
            pushNotificationsEnabled: true,
            showAvatars: true,
            showSignatures: true,
            autoPlayVideos: true,
            cellularDataMode: .wifiOnly
        )
        
        loadSettings()
        setupBindings()
    }
    
    private func setupBindings() {
        // Сохранение настроек при изменении
        $userSettings
            .debounce(for: 0.5, scheduler: RunLoop.main)
            .sink { [weak self] settings in
                self?.saveSettings(settings)
            }
            .store(in: &cancellables)
    }
    
    private func saveSettings(_ settings: UserSettings) {
        if let encoded = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(encoded, forKey: "userSettings")
        }
    }
    
    private func loadSettings() {
        if let data = UserDefaults.standard.data(forKey: "userSettings"),
           let settings = try? JSONDecoder().decode(UserSettings.self, from: data) {
            self.userSettings = settings
        }
    }
}

// MARK: - Вкладки навигации
extension AppState {
    enum Tab: String, CaseIterable {
        case news = "Новости"
        case forum = "Форум"
        case articles = "Статьи"
        case messages = "Сообщения"
        case notifications = "Уведомления"
        case profile = "Профиль"
        
        var icon: String {
            switch self {
            case .news: return "newspaper.fill"
            case .forum: return "bubble.left.and.bubble.right"
            case .articles: return "doc.text"
            case .messages: return "envelope"
            case .notifications: return "bell"
            case .profile: return "person.circle"
            }
        }
    }
}
