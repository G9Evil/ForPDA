//
//  RootView.swift
//  4PDA_iOS_Native
//
//  Корневой вид приложения с навигацией
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        Group {
            if !authManager.isAuthenticated {
                LoginView()
                    .environmentObject(authManager)
            } else {
                MainTabView()
                    .environmentObject(appState)
                    .environmentObject(authManager)
            }
        }
    }
}

// MARK: - Главный TabView
struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        TabView(selection: $appState.currentTab) {
            NewsFeedView()
                .tabItem {
                    Label(AppState.Tab.news.rawValue, systemImage: AppState.Tab.news.icon)
                }
                .tag(AppState.Tab.news)

            ForumView()
                .tabItem {
                    Label(AppState.Tab.forum.rawValue, systemImage: AppState.Tab.forum.icon)
                }
                .tag(AppState.Tab.forum)
            
            ArticlesView()
                .tabItem {
                    Label(AppState.Tab.articles.rawValue, systemImage: AppState.Tab.articles.icon)
                }
                .tag(AppState.Tab.articles)
            
            MessagesView()
                .tabItem {
                    Label(AppState.Tab.messages.rawValue, systemImage: AppState.Tab.messages.icon)
                }
                .tag(AppState.Tab.messages)
            
            NotificationsView()
                .tabItem {
                    Label(AppState.Tab.notifications.rawValue, systemImage: AppState.Tab.notifications.icon)
                }
                .tag(AppState.Tab.notifications)
            
            ProfileView()
                .tabItem {
                    Label(AppState.Tab.profile.rawValue, systemImage: AppState.Tab.profile.icon)
                }
                .tag(AppState.Tab.profile)
        }
        .accentColor(.blue)
    }
}

// MARK: - Экран входа
struct LoginView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var username = ""
    @State private var password = ""
    @State private var showingAlert = false
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 80))
                .foregroundColor(.blue)
            
            Text("4PDA")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Добро пожаловать")
                .foregroundColor(.secondary)
            
            VStack(spacing: 15) {
                TextField("Логин или email", text: $username)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                
                SecureField("Пароль", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            .padding(.horizontal, 40)
            
            Button(action: handleLogin) {
                HStack {
                    if authManager.isLoggingIn {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    }
                    Text(authManager.isLoggingIn ? "Вход..." : "Войти")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(username.isEmpty || password.isEmpty || authManager.isLoggingIn)
            .padding(.horizontal, 40)
            
            if let error = authManager.loginError {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
            }
            
            Spacer()
            
            Text("Приложение неофициальное")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .alert("Ошибка входа", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(authManager.loginError ?? "Неизвестная ошибка")
        }
    }
    
    private func handleLogin() {
        Task {
            do {
                try await authManager.login(username: username, password: password)
            } catch {
                showingAlert = true
            }
        }
    }
}

#Preview {
    RootView()
        .environmentObject(AppState())
        .environmentObject(AuthManager())
}
