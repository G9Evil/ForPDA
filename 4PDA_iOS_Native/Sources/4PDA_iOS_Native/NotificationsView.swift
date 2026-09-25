//
//  NotificationsView.swift
//  4PDA_iOS_Native
//
//  Экран уведомлений
//

import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedFilter: NotificationFilter = .all
    
    enum NotificationFilter: String, CaseIterable {
        case all = "Все"
        case replies = "Ответы"
        case mentions = "Упоминания"
        case messages = "Сообщения"
        case reputation = "Репутация"
    }
    
    // Демо-данные
    private let demoNotifications: [Notification] = [
        Notification(
            id: 1,
            type: .newReply,
            title: "Новый ответ в теме",
            message: "Пользователь Admin ответил в теме \"Правила форума\"",
            createDate: Date(),
            isRead: false,
            relatedTopicId: 1,
            relatedPostId: 100,
            relatedUserId: 1
        ),
        Notification(
            id: 2,
            type: .mention,
            title: "Вас упомянули",
            message: "Пользователь Expert упомянул вас в комментарии",
            createDate: Date().addingTimeInterval(-3600),
            isRead: false,
            relatedTopicId: 2,
            relatedPostId: 101,
            relatedUserId: 3
        ),
        Notification(
            id: 3,
            type: .reputation,
            title: "Изменение репутации",
            message: "Ваша репутация увеличена на +5",
            createDate: Date().addingTimeInterval(-7200),
            isRead: true,
            relatedTopicId: nil,
            relatedPostId: nil,
            relatedUserId: 5
        ),
        Notification(
            id: 4,
            type: .privateMessage,
            title: "Новое сообщение",
            message: "Пользователь Friend отправил вам сообщение",
            createDate: Date().addingTimeInterval(-86400),
            isRead: true,
            relatedTopicId: nil,
            relatedPostId: nil,
            relatedUserId: 6
        )
    ]
    
    private var filteredNotifications: [Notification] {
        switch selectedFilter {
        case .all:
            return demoNotifications
        case .replies:
            return demoNotifications.filter { $0.type == .newReply || $0.type == .quote }
        case .mentions:
            return demoNotifications.filter { $0.type == .mention }
        case .messages:
            return demoNotifications.filter { $0.type == .privateMessage }
        case .reputation:
            return demoNotifications.filter { $0.type == .reputation }
        }
    }
    
    private var unreadCount: Int {
        demoNotifications.filter { !$0.isRead }.count
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Фильтры
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(NotificationFilter.allCases, id: \.self) { filter in
                            Button(action: { selectedFilter = filter }) {
                                HStack {
                                    Text(filter.rawValue)
                                        .font(.caption)
                                        .fontWeight(selectedFilter == filter ? .bold : .regular)
                                    
                                    if filter == .all && unreadCount > 0 {
                                        Circle()
                                            .fill(Color.red)
                                            .frame(width: 8, height: 8)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(selectedFilter == filter ? Color.blue : Color.gray.opacity(0.2))
                                .foregroundColor(selectedFilter == filter ? .white : .primary)
                                .cornerRadius(20)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }
                
                // Список уведомлений
                List(filteredNotifications) { notification in
                    NotificationRow(notification: notification)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            markAsRead(notification)
                        }
                }
                .listStyle(PlainListStyle())
            }
            .navigationTitle("Уведомления")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: markAllAsRead) {
                        Text("Все")
                            .font(.caption)
                    }
                }
            }
        }
    }
    
    private func markAsRead(_ notification: Notification) {
        // TODO: Отметить как прочитанное через API
    }
    
    private func markAllAsRead() {
        // TODO: Отметить все как прочитанные
    }
}

// MARK: - Строка уведомления
struct NotificationRow: View {
    let notification: Notification
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconForType)
                .font(.title2)
                .foregroundColor(colorForType)
                .frame(width: 40, height: 40)
                .background(colorForType.opacity(0.2))
                .cornerRadius(10)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(notification.title)
                        .font(.headline)
                    
                    Spacer()
                    
                    Text(formatDate(notification.createDate))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Text(notification.message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            if !notification.isRead {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 10, height: 10)
            }
        }
        .padding(.vertical, 4)
        .opacity(notification.isRead ? 0.7 : 1.0)
    }
    
    private var iconForType: String {
        switch notification.type {
        case .newReply, .quote:
            return "bubble.left"
        case .mention:
            return "at"
        case .privateMessage:
            return "envelope"
        case .reputation:
            return "star.fill"
        case .news:
            return "newspaper"
        }
    }
    
    private var colorForType: Color {
        switch notification.type {
        case .newReply, .quote:
            return .blue
        case .mention:
            return .purple
        case .privateMessage:
            return .green
        case .reputation:
            return .orange
        case .news:
            return .red
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM HH:mm"
        return formatter.string(from: date)
    }
}

#Preview {
    NotificationsView()
        .environmentObject(AppState())
}
