import Foundation

final class AppContainer: Sendable {
    private let searchTracksUseCase: any SearchTracksUseCase

    init(
        session: URLSession = .shared,
        cacheTTL: TimeInterval = InMemorySearchCache.defaultTTL
    ) {
        let httpClient = URLSessionHTTPClient(session: session)
        let cache = InMemorySearchCache(ttl: cacheTTL)
        let repository = DefaultTrackSearchRepository(httpClient: httpClient, cache: cache)
        self.searchTracksUseCase = DefaultSearchTracksUseCase(repository: repository)
    }

    @MainActor
    func makeSearchViewModel() -> SearchViewModel {
        SearchViewModel(searchTracksUseCase: searchTracksUseCase)
    }
}
