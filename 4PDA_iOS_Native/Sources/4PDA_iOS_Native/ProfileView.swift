//
//  ProfileView.swift
//  4PDA_iOS_Native
//
//  Экран профиля пользователя
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var appState: AppState
    @State private var showingSettings = false
    @State private var showingEditProfile = false
    
    var user: User? {
        authManager.currentUser
    }
    
    var body: some View {
        NavigationStack {
            List {
                // Информация о пользователе
                if let user = user {
                    Section(header: Text("Профиль")) {
                        HStack(spacing: 16) {
                            // Аватар
                            ZStack {
                                Circle()
                                    .fill(Color.blue)
                                    .frame(width: 80, height: 80)
                                
                                Image(systemName: "person.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.white)
                                
                                // Индикатор онлайн
                                Circle()
                                    .fill(user.isOnline ? Color.green : Color.gray)
                                    .frame(width: 20, height: 20)
                                    .offset(x: 30, y: 30)
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text(user.username)
                                    .font(.title2)
                                    .fontWeight(.bold)
                                
                                if let rank = user.rank {
                                    Text(rank)
                                        .font(.caption)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 4)
                                        .background(Color.blue.opacity(0.2))
                                        .foregroundColor(.blue)
                                        .cornerRadius(12)
                                }
                                
                                HStack {
                                    Label("\(user.reputation)", systemImage: "star.fill")
                                        .foregroundColor(.orange)
                                    
                                    Label("\(user.postsCount)", systemImage: "bubble.left")
                                        .foregroundColor(.blue)
                                }
                                .font(.caption)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    
                    // Статистика
                    Section(header: Text("Статистика")) {
                        StatRow(title: "Сообщений", value: "\(user.postsCount)", icon: "bubble.left")
                        StatRow(title: "Репутация", value: "\(user.reputation)", icon: "star.fill")
                        StatRow(title: "На сайте с", value: formatDate(user.registrationDate), icon: "calendar")
                        StatRow(title: "Статус", value: user.isOnline ? "Онлайн" : "Офлайн", icon: "wifi")
                    }
                    
                    // Действия
                    Section(header: Text("Действия")) {
                        Button(action: { showingEditProfile = true }) {
                            HStack {
                                Image(systemName: "pencil.circle")
                                    .foregroundColor(.blue)
                                Text("Редактировать профиль")
                            }
                        }
                        
                        NavigationLink(destination: FavoritesView()) {
                            HStack {
                                Image(systemName: "bookmark.fill")
                                    .foregroundColor(.orange)
                                Text("Избранное")
                            }
                        }
                        
                        NavigationLink(destination: HistoryView()) {
                            HStack {
                                Image(systemName: "clock.fill")
                                    .foregroundColor(.purple)
                                Text("История просмотра")
                            }
                        }
                    }
                    
                    // Настройки
                    Section(header: Text("Настройки")) {
                        NavigationLink(destination: SettingsView()) {
                            HStack {
                                Image(systemName: "gearshape.fill")
                                    .foregroundColor(.gray)
                                Text("Настройки приложения")
                            }
                        }
                        
                        Button(action: handleLogout) {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .foregroundColor(.red)
                                Text("Выйти")
                                    .foregroundColor(.red)
                            }
                        }
                    }
                } else {
                    Section {
                        Text("Ошибка загрузки профиля")
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Профиль")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingSettings = true }) {
                        Image(systemName: "gearshape")
                    }
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView()
        }
    }
    
    private func handleLogout() {
        authManager.logout()
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Строка статистики
struct StatRow: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            Text(title)
                .foregroundColor(.primary)
            
            Spacer()
            
            Text(value)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Избранное
struct FavoritesView: View {
    var body: some View {
        List {
            Text("Избранные темы и статьи будут здесь")
                .foregroundColor(.secondary)
        }
        .navigationTitle("Избранное")
    }
}

// MARK: - История
struct HistoryView: View {
    var body: some View {
        List {
            Text("История просмотра будет здесь")
                .foregroundColor(.secondary)
        }
        .navigationTitle("История")
    }
}

// MARK: - Настройки
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        Form {
            Section(header: Text("Внешний вид")) {
                Picker("Тема", selection: $appState.userSettings.theme) {
                    ForEach(UserSettings.AppTheme.allCases, id: \.self) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
                
                Picker("Размер шрифта", selection: $appState.userSettings.fontSize) {
                    ForEach(UserSettings.FontSize.allCases, id: \.self) { size in
                        Text(size.rawValue).tag(size)
                    }
                }
                
                Toggle("Показывать аватары", isOn: $appState.userSettings.showAvatars)
                Toggle("Показывать подписи", isOn: $appState.userSettings.showSignatures)
            }
            
            Section(header: Text("Уведомления")) {
                Toggle("Уведомления", isOn: $appState.userSettings.notificationsEnabled)
                Toggle("Push-уведомления", isOn: $appState.userSettings.pushNotificationsEnabled)
            }
            
            Section(header: Text("Данные")) {
                Picker("Мобильные данные", selection: $appState.userSettings.cellularDataMode) {
                    ForEach(UserSettings.CellularDataMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                
                Toggle("Автовоспроизведение видео", isOn: $appState.userSettings.autoPlayVideos)
            }
            
            Section(header: Text("О приложении")) {
                HStack {
                    Text("Версия")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }
                
                Text("Неофициальный клиент 4PDA для iOS")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Настройки")
    }
}

// MARK: - Редактирование профиля
struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @State private var status = ""
    @State private var about = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Информация")) {
                    TextField("Статус", text: $status)
                    TextEditor(text: $about)
                        .frame(height: 100)
                        .overlay(
                            Text("О себе")
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 8)
                                .opacity(about.isEmpty ? 1 : 0),
                            alignment: .topLeading
                        )
                }
            }
            .navigationTitle("Редактировать")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthManager())
        .environmentObject(AppState())
}
