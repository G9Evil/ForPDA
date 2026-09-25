//
//  MessagesView.swift
//  4PDA_iOS_Native
//
//  Экран личных сообщений (QMS)
//

import SwiftUI

struct MessagesView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var selectedDialog: QMSDialog?
    
    // Демо-данные
    private let demoDialogs: [QMSDialog] = [
        QMSDialog(
            id: 1,
            participant: User(id: 5, username: "User123", avatarURL: nil, reputation: 50, postsCount: 100, registrationDate: Date(), isOnline: true, rank: "Пользователь"),
            lastMessage: PrivateMessage(
                id: 1,
                from: User(id: 5, username: "User123", avatarURL: nil, reputation: 50, postsCount: 100, registrationDate: Date(), isOnline: true, rank: "Пользователь"),
                to: User(id: 1, username: "CurrentUser", avatarURL: nil, reputation: 0, postsCount: 0, registrationDate: Date(), isOnline: true, rank: "Пользователь"),
                subject: "Привет!",
                content: "Как дела?",
                createDate: Date(),
                isRead: false,
                isDeleted: false
            ),
            unreadCount: 2,
            messagesCount: 15
        ),
        QMSDialog(
            id: 2,
            participant: User(id: 6, username: "Friend", avatarURL: nil, reputation: 200, postsCount: 500, registrationDate: Date(), isOnline: false, rank: "Друг"),
            lastMessage: PrivateMessage(
                id: 2,
                from: User(id: 1, username: "CurrentUser", avatarURL: nil, reputation: 0, postsCount: 0, registrationDate: Date(), isOnline: true, rank: "Пользователь"),
                to: User(id: 6, username: "Friend", avatarURL: nil, reputation: 200, postsCount: 500, registrationDate: Date(), isOnline: false, rank: "Друг"),
                subject: "Re: Встреча",
                content: "Договорились!",
                createDate: Date().addingTimeInterval(-3600),
                isRead: true,
                isDeleted: false
            ),
            unreadCount: 0,
            messagesCount: 42
        )
    ]
    
    var body: some View {
        NavigationStack {
            List(demoDialogs) { dialog in
                DialogRow(dialog: dialog)
                    .onTapGesture {
                        selectedDialog = dialog
                    }
            }
            .navigationTitle("Сообщения")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {}) {
                        Image(systemName: "square.and.pencil")
                    }
                }
            }
            .overlay {
                if demoDialogs.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "envelope.open")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("Нет сообщений")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Начните новый диалог")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .sheet(item: $selectedDialog) { dialog in
            ChatView(dialog: dialog)
        }
    }
}

// MARK: - Строка диалога
struct DialogRow: View {
    let dialog: QMSDialog
    
    var body: some View {
        HStack(spacing: 12) {
            // Аватар
            Circle()
                .fill(dialog.participant.isOnline ? Color.green : Color.gray)
                .frame(width: 50, height: 50)
                .overlay(
                    Image(systemName: "person.fill")
                        .foregroundColor(.white)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(dialog.participant.username)
                        .font(.headline)
                    
                    Spacer()
                    
                    Text(formatDate(dialog.lastMessage.createDate))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Text(dialog.lastMessage.subject)
                    .font(.subheadline)
                    .lineLimit(1)
                
                Text(dialog.lastMessage.content)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            if dialog.unreadCount > 0 {
                Circle()
                    .fill(Color.blue)
                    .frame(minWidth: 20, minHeight: 20)
                    .padding(.horizontal, 8)
                    .overlay(
                        Text("\(dialog.unreadCount)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    )
            }
        }
        .padding(.vertical, 4)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - Экран чата
struct ChatView: View {
    let dialog: QMSDialog
    @State private var messageText = ""
    
    private let messages = [
        PrivateMessage(
            id: 1,
            from: User(id: 5, username: "User123", avatarURL: nil, reputation: 50, postsCount: 100, registrationDate: Date(), isOnline: true, rank: "Пользователь"),
            to: User(id: 1, username: "CurrentUser", avatarURL: nil, reputation: 0, postsCount: 0, registrationDate: Date(), isOnline: true, rank: "Пользователь"),
            subject: "Привет!",
            content: "Привет! Как дела?",
            createDate: Date().addingTimeInterval(-3600),
            isRead: true,
            isDeleted: false
        ),
        PrivateMessage(
            id: 2,
            from: User(id: 1, username: "CurrentUser", avatarURL: nil, reputation: 0, postsCount: 0, registrationDate: Date(), isOnline: true, rank: "Пользователь"),
            to: User(id: 5, username: "User123", avatarURL: nil, reputation: 50, postsCount: 100, registrationDate: Date(), isOnline: true, rank: "Пользователь"),
            subject: "Re: Привет!",
            content: "Привет! Всё отлично, спасибо!",
            createDate: Date().addingTimeInterval(-1800),
            isRead: true,
            isDeleted: false
        )
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // Список сообщений
            List(messages) { message in
                MessageBubble(message: message, isCurrentUser: message.from.id == 1)
            }
            
            Divider()
            
            // Поле ввода
            HStack(spacing: 12) {
                TextField("Введите сообщение...", text: $messageText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button(action: sendMessage) {
                    Image(systemName: "paperplane.fill")
                        .font(.title2)
                        .foregroundColor(messageText.isEmpty ? .gray : .blue)
                }
                .disabled(messageText.isEmpty)
            }
            .padding()
        }
        .navigationTitle(dialog.participant.username)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func sendMessage() {
        messageText = ""
        // TODO: Отправка через API
    }
}

// MARK: - Пузырь сообщения
struct MessageBubble: View {
    let message: PrivateMessage
    let isCurrentUser: Bool
    
    var body: some View {
        HStack {
            if !isCurrentUser {
                Image(systemName: "person.circle.fill")
                    .foregroundColor(.blue)
            }
            
            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .padding()
                    .background(isCurrentUser ? Color.blue : Color.gray.opacity(0.2))
                    .foregroundColor(isCurrentUser ? .white : .primary)
                    .cornerRadius(16)
                
                Text(formatTime(message.createDate))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            if isCurrentUser {
                Image(systemName: "checkmark.seal.fill")
                    .font(.caption)
                    .foregroundColor(message.isRead ? .blue : .gray)
            }
        }
        .padding(.vertical, 4)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

#Preview {
    MessagesView()
        .environmentObject(AuthManager())
}
