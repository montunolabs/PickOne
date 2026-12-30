import Foundation

struct DefaultMovieThemeRepository: MovieThemeRepository {
    private let client: any MovieKeywordClient
    private let cacheStore: any CacheStore
    private let ttl: TimeInterval

    init(client: any MovieKeywordClient, cacheStore: any CacheStore, ttl: TimeInterval) {
        self.client = client
        self.cacheStore = cacheStore
        self.ttl = ttl
    }

    func getThemeKeywords(movieID: Int) async throws -> Set<ThemeKeyword> {
        let key = CacheKey(rawValue: "movie.themes.\(movieID)")
        if let cached = await cacheStore.get(for: key, as: Set<ThemeKeyword>.self), !cached.isExpired {
            return cached.value
        }
        let keywords = try await MovieThemeMapper.map(client.getKeywords(movieID: movieID))
        await cacheStore.set(value: keywords, for: key, ttl: ttl)
        return keywords
    }
}
