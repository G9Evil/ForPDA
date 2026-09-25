//
//  ForumView.swift
//  4PDA_iOS_Native
//
//  Экран форума: живые темы из ленты 4pda.to + разделы
//

import SwiftUI

// MARK: - ViewModel форума

@MainActor
final class ForumFeedViewModel: ObservableObject {
    @Published var topics: [ForumTopicFeed] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var searchText = ""

    private let client = APIClient.shared

    var filtered: [ForumTopicFeed] {
        let q = searchText.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return topics }
        return topics.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.summary.localizedCaseInsensitiveContains(q)
        }
    }

    func loadIfNeeded() async {
        guard topics.isEmpty, !isLoading else { return }
        await load()
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            topics = try await client.fetchForumTopics()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refresh() async { await load() }
}

// MARK: - Быстрые ссылки на разделы форума (реальные id тем/разделов 4PDA)

struct ForumSectionLink: Identifiable {
    let id: Int
    let name: String
    let icon: String
    let url: String
}

let popularForumSections: [ForumSectionLink] = [
    ForumSectionLink(id: 1, name: "Apple", icon: "apple.logo",
                     url: "https://4pda.to/forum/index.php?showforum=51"),
    ForumSectionLink(id: 2, name: "Android", icon: "robot",
                     url: "https://4pda.to/forum/index.php?showforum=84"),
    ForumSectionLink(id: 3, name: "Windows", icon: "windowslogo",
                     url: "https://4pda.to/forum/index.php?showforum=169"),
    ForumSectionLink(id: 4, name: "Honor", icon: "crown",
                     url: "https://4pda.to/forum/index.php?showforum=1017"),
    ForumSectionLink(id: 5, name: "Xiaomi", icon: "circle.hexagongrid.fill",
                     url: "https://4pda.to/forum/index.php?showforum=683"),
    ForumSectionLink(id: 6, name: "Samsung", icon: "s.square.fill",
                     url: "https://4pda.to/forum/index.php?showforum=166"),
    ForumSectionLink(id: 7, name: "Планшеты", icon: "ipad",
                     url: "https://4pda.to/forum/index.php?showforum=104"),
    ForumSectionLink(id: 8, name: "Наушники", icon: "headphones",
                     url: "https://4pda.to/forum/index.php?showforum=1100")
]

// MARK: - ForumView

struct ForumView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var viewModel = ForumFeedViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.topics.isEmpty && viewModel.isLoading {
                    VStack(spacing: 16) {
                        ProgressView()
                        Text("Загружаем форум…").foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if viewModel.topics.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.system(size: 52)).foregroundColor(.secondary)
                        Text(viewModel.errorMessage ?? "Не удалось загрузить темы")
                            .foregroundColor(.secondary).multilineTextAlignment(.center)
                        Button("Повторить") { Task { await viewModel.load() } }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else {
                    List {
                        Section("Популярные разделы") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(popularForumSections) { section in
                                        SectionChip(section: section)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .listRowSeparator(.hidden)
                        }

                        Section("Свежие темы") {
                            ForEach(viewModel.filtered) { topic in
                                ForumTopicRow(topic: topic)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Форум")
            .searchable(text: $viewModel.searchText, prompt: "Поиск по темам")
            .refreshable { await viewModel.refresh() }
            .task { await viewModel.loadIfNeeded() }
        }
    }
}

// MARK: - Чип раздела

struct SectionChip: View {
    let section: ForumSectionLink
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let url = URL(string: section.url) { openURL(url) }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: section.icon)
                    .font(.title3)
                    .foregroundColor(.accentColor)
                Text(section.name)
                    .font(.caption)
                    .foregroundColor(.primary)
            }
            .frame(width: 74, height: 64)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}

// MARK: - Строка темы форума

struct ForumTopicRow: View {
    let topic: ForumTopicFeed
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let url = URL(string: topic.url) { openURL(url) }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                if let imageURL = topic.imageURL {
                    CachedAsyncImage(url: imageURL, height: 54)
                        .frame(width: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.accentColor.opacity(0.12))
                        .frame(width: 72, height: 54)
                        .overlay(
                            Image(systemName: "bubble.left.and.text.bubble.right")
                                .foregroundColor(.accentColor)
                        )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(topic.title)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)
                        .foregroundColor(.primary)
                    if !topic.summary.isEmpty {
                        Text(topic.summary)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                    HStack(spacing: 6) {
                        if let cat = topic.category {
                            Text(cat)
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.accentColor)
                        }
                        if let date = topic.pubDate {
                            Text(date.formatted(.relative(presentation: .named)))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Строка темы
struct TopicRow: View {
    let topic: ForumTopic
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: topicIcon)
                .font(.title2)
                .foregroundColor(topicColor)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    if topic.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                    
                    if topic.isClosed {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                    
                    Text(topic.title)
                        .font(.headline)
                        .lineLimit(2)
                    
                    Spacer()
                    
                    if topic.hasNewPosts {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 8, height: 8)
                    }
                }
                
                HStack {
                    Text(topic.author.username)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("•")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("\(topic.postsCount) сообщений")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(formatDate(topic.lastPostDate))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private var topicIcon: String {
        if topic.isPinned { return "pin" }
        if topic.isClosed { return "lock" }
        return "bubble.left"
    }
    
    private var topicColor: Color {
        if topic.isPinned { return .orange }
        if topic.isClosed { return .red }
        return .blue
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yy"
        return formatter.string(from: date)
    }
}

// MARK: - Детали категории
struct CategoryDetailView: View {
    let category: ForumCategory
    
    var body: some View {
        List {
            Text(category.description)
                .font(.caption)
                .foregroundColor(.secondary)
            
            if let topics = category.topics {
                ForEach(topics) { topic in
                    TopicRow(topic: topic)
                }
            } else {
                Text("Нет тем в этой категории")
                    .foregroundColor(.secondary)
                    .italic()
            }
        }
        .navigationTitle(category.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    ForumView()
        .environmentObject(AppState())
        .environmentObject(AuthManager())
}
