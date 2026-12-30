import Foundation
@testable import PickOne
import Testing

@Suite("Movie themes from TMDB keywords")
struct MovieThemeTests {
    private let transport = MockHTTPTransport()

    @Test("known keywords become themes and the rest are ignored")
    func requestsAndMapsKeywords() async throws {
        let sut = makeSUT()

        let keywords = try await sut.getThemeKeywords(movieID: 42)

        #expect(keywords == [
            ThemeKeyword(id: 9715, theme: .superheroes),
            ThemeKeyword(id: 12377, theme: .zombies),
        ])
        #expect(transport.capturedRequests.first?.url?.path == "/3/movie/42/keywords")
    }

    @Test("a second request for the same movie uses the cache")
    func cachesThemes() async throws {
        let sut = makeSUT()

        _ = try await sut.getThemeKeywords(movieID: 42)
        _ = try await sut.getThemeKeywords(movieID: 42)

        #expect(transport.capturedRequests.count == 1)
    }

    private func makeSUT() -> DefaultMovieThemeRepository {
        transport.setSuccessResponse(data: Data(
            """
            {"id": 42, "keywords": [
              {"id": 9715, "name": "superhero"},
              {"id": 12377, "name": "Zombie"},
              {"id": 179430, "name": "aftercreditsstinger"}
            ]}
            """.utf8
        ))
        return DefaultMovieThemeRepository(
            client: TMDBMovieKeywordClient(
                httpClient: URLSessionHTTPClient(
                    baseURL: "https://api.themoviedb.org/3",
                    session: transport.createMockSession()
                ),
                apiKey: "test-token"
            ),
            cacheStore: MemoryCacheStore(),
            ttl: 60
        )
    }
}
