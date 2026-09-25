//
//  AuthManager.swift
//  4PDA_iOS_Native
//
//  Управление аутентификацией
//

import Foundation
import Combine

class AuthManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoggingIn = false
    @Published var loginError: String?
    
    private var cancellables = Set<AnyCancellable>()
    private let sessionKey = "session_token"
    private let userKey = "current_user"
    
    init() {
        checkExistingSession()
    }
    
    func checkExistingSession() {
        guard let tokenData = UserDefaults.standard.data(forKey: sessionKey),
              let token = String(data: tokenData, encoding: .utf8),
              !token.isEmpty else {
            isAuthenticated = false
            return
        }
        
        // Проверяем валидность токена
        loadCurrentUser()
    }
    
    func login(username: String, password: String) async throws {
        isLoggingIn = true
        loginError = nil
        
        defer {
            isLoggingIn = false
        }
        
        // TODO: Реальная авторизация через API 4PDA
        // Это заглушка для демонстрации
        try await Task.sleep(nanoseconds: 1_000_000_000)
        
        // Симуляция успешного входа
        let mockUser = User(
            id: 1,
            username: username,
            avatarURL: nil,
            reputation: 0,
            postsCount: 0,
            registrationDate: Date(),
            isOnline: true,
            rank: "Пользователь"
        )
        
        self.currentUser = mockUser
        self.isAuthenticated = true
        
        saveSession(token: "mock_token_\(username)")
        saveUser(user: mockUser)
    }
    
    func logout() {
        currentUser = nil
        isAuthenticated = false
        
        UserDefaults.standard.removeObject(forKey: sessionKey)
        UserDefaults.standard.removeObject(forKey: userKey)
    }
    
    private func saveSession(token: String) {
        if let tokenData = token.data(using: .utf8) {
            UserDefaults.standard.set(tokenData, forKey: sessionKey)
        }
    }
    
    private func loadCurrentUser() {
        guard let userData = UserDefaults.standard.data(forKey: userKey),
              let user = try? JSONDecoder().decode(User.self, from: userData) else {
            isAuthenticated = false
            return
        }
        
        self.currentUser = user
        self.isAuthenticated = true
    }
    
    private func saveUser(user: User) {
        if let encoded = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(encoded, forKey: userKey)
        }
    }
    
    func updateReputation(delta: Int) {
        guard var user = currentUser else { return }
        // В реальности это делается через API
        let updatedUser = User(
            id: user.id,
            username: user.username,
            avatarURL: user.avatarURL,
            reputation: user.reputation + delta,
            postsCount: user.postsCount,
            registrationDate: user.registrationDate,
            isOnline: user.isOnline,
            rank: user.rank
        )
        self.currentUser = updatedUser
        saveUser(user: updatedUser)
    }
}
