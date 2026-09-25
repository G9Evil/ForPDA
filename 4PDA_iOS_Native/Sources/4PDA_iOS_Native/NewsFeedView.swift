//
//  NewsFeedView.swift
//  4PDA_iOS_Native
//
//  Главная страница — новостная лента, загружается прямо с сайта 4pda.to (RSS)
//

import SwiftUI

// MARK: - ViewModel ленты новостей

@MainActor
final class NewsFeedViewModel: ObservableObject {
    @Published var items: [NewsItem] = []
    @Published var isLoading = false
    @Published var isRefreshing = false
    @Published var errorMessage: String?
    @Published var searchText = ""
    @Published var selectedCategory: String? = nil
    @Published var loadedAt: Date?

    private let client = APIClient.shared

    /// Категории, собранные из реальной ленты
    var categories: [String] {
        var seen = Set<String>()
        return items.compactMap { $0.category }.filter { seen.insert($0).inserted }
    }

    var filtered: [NewsItem] {
        var result = items
        if let cat = selectedCategory {
            result = result.filter { $0.category == cat }
        }
        let q = searchText.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(q) ||
                $0.summary.localizedCaseInsensitiveContains(q)
            }
        }
        return result
    }

    func loadIfNeeded() async {
        guard items.isEmpty, !isLoading else { return }
        await load()
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            items = try await client.fetchNews()
            loadedAt = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refresh() async {
        isRefreshing = true
        errorMessage = nil
        defer { isRefreshing = false }
        do {
            items = try await client.fetchNews()
            loadedAt = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Главная экран «Новости»

struct NewsFeedView: View {
    @StateObject private var viewModel = NewsFeedViewModel()
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.items.isEmpty && viewModel.isLoading {
                    loadingView
                } else if viewModel.items.isEmpty {
                    emptyOrErrorView
                } else {
                    feedList
                }
            }
            .navigationTitle("Новости")
            .searchable(text: $viewModel.searchText, prompt: "Поиск по новостям")
            .refreshable { await viewModel.refresh() }
            .task { await viewModel.loadIfNeeded() }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            Task { await viewModel.refresh() }
                        } label: {
                            Label("Обновить", systemImage: "arrow.clockwise")
                        }
                        NavigationLink(destination: SettingsView()) {
                            Label("Настройки", systemImage: "gearshape")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }

    // MARK: Список

    private var feedList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                categoryChips
                ForEach(viewModel.filtered) { news in
                    NavigationLink(destination: NewsDetailView(news: news)) {
                        NewsCardView(news: news)
                    }
                    .buttonStyle(.plain)
                    Divider().padding(.leading, 16)
                }
                footer
            }
        }
        .background(Color(.systemGroupedBackground))
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "Все", isOn: viewModel.selectedCategory == nil) {
                    viewModel.selectedCategory = nil
                }
                ForEach(viewModel.categories, id: \.self) { cat in
                    chip(title: cat, isOn: viewModel.selectedCategory == cat) {
                        viewModel.selectedCategory = (viewModel.selectedCategory == cat) ? nil : cat
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private func chip(title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isOn ? Color.accentColor : Color(.secondarySystemBackground))
                .foregroundColor(isOn ? .white : .primary)
                .clipShape(Capsule())
        }
    }

    private var footer: some View {
        VStack(spacing: 4) {
            if let loadedAt = viewModel.loadedAt {
                Text("Обновлено \(loadedAt.formatted(date: .omitted, time: .shortened)) · источник: 4pda.to")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    // MARK: Состояния

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Загружаем новости с 4pda.to…")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyOrErrorView: some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 52))
                .foregroundColor(.secondary)
            Text(viewModel.errorMessage ?? "Нет новостей")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 32)
            Button {
                Task { await viewModel.load() }
            } label: {
                Text("Повторить")
                    .fontWeight(.semibold)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            if viewModel.isLoading { ProgressView() }
        }
    }
}

// MARK: - Карточка новости

struct NewsCardView: View {
    let news: NewsItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let imageURL = news.imageURL {
                CachedAsyncImage(url: imageURL, height: 190)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            HStack(spacing: 8) {
                if let category = news.category {
                    Text(category)
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.accentColor.opacity(0.12))
                        .clipShape(Capsule())
                }
                if !news.timeAgoText.isEmpty {
                    Text(news.timeAgoText)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Text(news.title)
                .font(.headline)
                .lineLimit(3)
                .multilineTextAlignment(.leading)

            if !news.summary.isEmpty {
                Text(news.summary)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }

            HStack(spacing: 16) {
                if let author = news.author {
                    Label(author, systemImage: "person.circle")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Label("Комментарии", systemImage: "bubble.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}

// MARK: - Детальный экран новости

struct NewsDetailView: View {
    let news: NewsItem
    @Environment(\.openURL) private var openURL
    @State private var showingComments = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let imageURL = news.imageURL {
                    CachedAsyncImage(url: imageURL, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                Text(news.title)
                    .font(.title2.bold())

                HStack(spacing: 10) {
                    if let category = news.category {
                        Text(category)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.accentColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.accentColor.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    if !news.timeAgoText.isEmpty {
                        Text(news.timeAgoText)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    if let author = news.author {
                        Text("· \(author)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Divider()

                // Текст анонса статьи
                Text(news.summary.isEmpty ? "Полный текст доступен на сайте 4pda.to" : news.summary)
                    .font(.body)

                if !news.tags.isEmpty {
                    FlowTagsView(tags: news.tags)
                }

                VStack(spacing: 12) {
                    Button {
                        if let url = URL(string: news.url) { openURL(url) }
                    } label: {
                        Label("Читать полностью на 4pda.to", systemImage: "safari")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)

                    if let commentsURL = news.commentsURL, let url = URL(string: commentsURL) {
                        Button {
                            showingComments = true
                        } label: {
                            Label("Комментарии на сайте", systemImage: "bubble.left.and.bubble.right")
                                .font(.body.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                        .sheet(isPresented: $showingComments) {
                            WebSheetView(url: url, title: "Комментарии")
                        }
                    }
                }
                .padding(.top, 8)
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Новость")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                ShareLink(item: shareURL) {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
    }

    private var shareURL: URL {
        URL(string: news.url) ?? URL(string: "https://4pda.to")!
    }
}

// MARK: - Теги (переносной поток)

struct FlowTagsView: View {
    let tags: [String]

    var body: some View {
        // Простая разбивка на строки по ~4 тега
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)],
                  alignment: .leading, spacing: 8) {
            ForEach(tags, id: \.self) { tag in
                Text("#\(tag)")
                    .font(.caption)
                    .foregroundColor(.accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.accentColor.opacity(0.1))
                    .clipShape(Capsule())
            }
        }
    }
}

// MARK: - Встроенный браузер (SFSafariViewController-подобный sheet)

#if canImport(WebKit)
import WebKit

struct WebSheetView: View {
    let url: URL
    let title: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            WebView(url: url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Готово") { dismiss() }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        ShareLink(item: url) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
        }
    }
}

struct WebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
#else
// Заглушка для сборки вне iOS
struct WebSheetView: View {
    let url: URL
    let title: String
    var body: some View {
        Text("Web view недоступен на этой платформе")
    }
}
#endif
