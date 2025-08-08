import XCTest
import ComposableArchitecture
import AppFeature
import ArticlesListFeature
import ArticleFeature
import Models

final class AppFeatureTests: XCTestCase {
    
    @MainActor
    func testOpenArticleFromListNavigatesToArticleScreen() async {
        let article = ArticlePreview.mock
        
        let store = TestStore(
            initialState: AppFeature.State(
                articlesList: ArticlesListFeature.State(
                    articles: [article],
                    isLoading: false
                )
            )
        ) {
            AppFeature()
        }
        
        await store.send(\.articlesList.articleTapped, article) {
            $0.articlesPath.append(.article(ArticleFeature.State(articlePreview: article)))
            $0.isShowingTabBar = false
        }
    }
}
