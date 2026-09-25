//
//  ArticlesView.swift
//  4PDA_iOS_Native
//
//  Экран статей
//

import SwiftUI

struct ArticlesView: View {
    @EnvironmentObject var appState: AppState
    @State private var searchText = ""
    @State private var selectedCategory: String = "Все"
    
    private let categories = ["Все", "Новости", "Обзоры", "Инструкции", "Аналитика"]
    
    // Демо-данные
    private let demoArticles: [Article] = [
        Article(
            id: 1,
            title: "Новый флагманский смартфон представлен официально",
            summary: "Полный обзор характеристик и возможностей нового устройства",
            content: "Полный текст статьи...",
            author: User(id: 2, username: "Editor", avatarURL: nil, reputation: 500, postsCount: 200, registrationDate: Date(), isOnline: false, rank: "Редактор"),
            createDate: Date(),
            commentsCount: 45,
            viewsCount: 1200,
            likesCount: 89,
            imageURL: nil,
            category: "Новости",
            tags: ["смартфон", "новинка", "обзор"]
        ),
        Article(
            id: 2,
            title: "Как выбрать лучший смартфон в 2024 году",
            summary: "Подробное руководство по выбору смартфона под любые задачи",
            content: "Полный текст статьи...",
            author: User(id: 3, username: "Expert", avatarURL: nil, reputation: 800, postsCount: 350, registrationDate: Date(), isOnline: true, rank: "Эксперт"),
            createDate: Date().addingTimeInterval(-86400),
            commentsCount: 78,
            viewsCount: 3500,
            likesCount: 156,
            imageURL: nil,
            category: "Инструкции",
            tags: ["выбор", "советы", "2024"]
        )
    ]
    
    private var filteredArticles: [Article] {
        var articles = demoArticles
        
        if selectedCategory != "Все" {
            articles = articles.filter { $0.category == selectedCategory }
        }
        
        if !searchText.isEmpty {
            articles = articles.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.summary.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return articles
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Категории
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(categories, id: \.self) { category in
                            Button(action: { selectedCategory = category }) {
                                Text(category)
                                    .font(.caption)
                                    .fontWeight(selectedCategory == category ? .bold : .regular)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                    .foregroundColor(selectedCategory == category ? .white : .primary)
                                    .cornerRadius(20)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }
                
                // Список статей
                List(filteredArticles) { article in
                    ArticleRow(article: article)
                        .onTapGesture {
                            appState.selectedArticle = article
                        }
                }
                .listStyle(PlainListStyle())
            }
            .navigationTitle("Статьи")
            .searchable(text: $searchText, prompt: "Поиск статей")
        }
    }
}

// MARK: - Строка статьи
struct ArticleRow: View {
    let article: Article
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                // Изображение (заглушка)
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 80, height: 80)
                    .cornerRadius(8)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(article.title)
                        .font(.headline)
                        .lineLimit(2)
                    
                    Text(article.summary)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                    
                    HStack {
                        Label(article.author.username, systemImage: "person.circle")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Label("\(article.viewsCount)", systemImage: "eye")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        
                        Label("\(article.likesCount)", systemImage: "heart")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            HStack {
                ForEach(article.tags.prefix(3), id: \.self) { tag in
                    Text("#\(tag)")
                        .font(.caption2)
                        .foregroundColor(.blue)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    ArticlesView()
        .environmentObject(AppState())
}
