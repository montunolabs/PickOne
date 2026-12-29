import Foundation
@testable import PickOne
import Testing

@Suite("MovieRepository Tests", .serialized)
struct MovieRepositoryTests {
    private func makeSUT(
        client: MockMovieCatalogClient = MockMovieCatalogClient(),
        cacheStore: TestCacheStore = TestCacheStore()
    ) -> (DefaultMovieRepository, MockMovieCatalogClient, TestCacheStore) {
        let ttl = CacheTTL(
            discovery: 60,
            detail: 60,
            similar: 60,
            credits: 60
        )
        let repo = DefaultMovieRepository(
            client: client,
            cacheStore: cacheStore,
            ttl: ttl
        )
        return (repo, client, cacheStore)
    }

    @Test("Return cache when not expired")
    func returnsCachedValueWhenFresh() async throws {
        let (sut, client, cache) = makeSUT()
        let key = CacheKey(rawValue: "discovery.topRated.es-ES.page.1")
        let cachedPage = MoviePage(page: 1, totalPages: 2, movies: [TestFixtures.movieSummaryA])
        await cache.seed(value: cachedPage, for: key, expiresAt: Date().addingTimeInterval(60))

        let result = try await sut.getTopRated(page: 1, contentLocale: .spanish, policy: .returnCacheElseLoad)

        #expect(result.value == cachedPage)
        #expect(result.isStale == false)
        #expect(await client.topRatedCallCount == 0)
    }

    @Test("Return stale cache and refresh in background")
    func returnsStaleCacheAndRefreshes() async throws {
        let (sut, client, cache) = makeSUT()
        let key = CacheKey(rawValue: "discovery.topRated.es-ES.page.1")
        let cachedPage = MoviePage(page: 1, totalPages: 2, movies: [TestFixtures.movieSummaryA])
        await cache.seed(value: cachedPage, for: key, expiresAt: Date().addingTimeInterval(-10))

        let result = try await sut.getTopRated(page: 1, contentLocale: .spanish, policy: .returnCacheElseLoad)

        #expect(result.value == cachedPage)
        #expect(result.isStale == true)

        try await Task.sleep(nanoseconds: 100_000_000)
        let refreshed = await cache.get(for: key, as: MoviePage.self)?.value

        #expect(refreshed == TestFixtures.topRatedPage)
        #expect(await client.topRatedCallCount == 1)
    }

    @Test("Refresh policy ignores cache")
    func refreshPolicyFetchesFromNetwork() async throws {
        let (sut, client, cache) = makeSUT()
        let key = CacheKey(rawValue: "discovery.topRated.es-ES.page.1")
        let cachedPage = MoviePage(page: 1, totalPages: 2, movies: [TestFixtures.movieSummaryA])
        await cache.seed(value: cachedPage, for: key, expiresAt: Date().addingTimeInterval(60))

        let result = try await sut.getTopRated(page: 1, contentLocale: .spanish, policy: .refresh)

        #expect(result.value == TestFixtures.topRatedPage)
        #expect(result.isStale == false)
        #expect(await client.topRatedCallCount == 1)
        #expect(await client.topRatedContentLocales == [.spanish])
    }

    @Test("Deduplicates concurrent refresh requests")
    func deduplicatesInFlightRequests() async throws {
        let (sut, client, _) = makeSUT()
        await client.setDelay(nanoseconds: 150_000_000)

        async let first = sut.getTopRated(page: 1, contentLocale: .spanish, policy: .refresh)
        async let second = sut.getTopRated(page: 1, contentLocale: .spanish, policy: .refresh)

        let result1 = try await first
        let result2 = try await second

        #expect(result1.value == TestFixtures.topRatedPage)
        #expect(result2.value == TestFixtures.topRatedPage)
        #expect(await client.topRatedCallCount == 1)
    }

    @Test("movie details are cached per content locale")
    func isolatesMovieDetailLocales() async throws {
        let (sut, client, _) = makeSUT()

        let english = try await sut.getMovieDetail(
            id: 1, contentLocale: .english, policy: .returnCacheElseLoad
        )
        let spanish = try await sut.getMovieDetail(
            id: 1, contentLocale: .spanish, policy: .returnCacheElseLoad
        )
        let englishAgain = try await sut.getMovieDetail(
            id: 1, contentLocale: .english, policy: .returnCacheElseLoad
        )

        #expect(english.value.title == "Movie A")
        #expect(spanish.value.title == "Película A")
        #expect(englishAgain.value.title == english.value.title)
        #expect(await client.requestedLocales == [.english, .spanish])
    }

    @Test("similar movies are cached per content locale")
    func isolatesSimilarMovieLocales() async throws {
        let (sut, client, _) = makeSUT()

        for locale in [MovieContentLocale.english, .spanish, .english] {
            _ = try await sut.getSimilarMovies(
                id: 1, page: 1, contentLocale: locale, policy: .returnCacheElseLoad
            )
        }

        #expect(await client.similarContentLocales == [.english, .spanish])
    }

    @Test("concurrent movie detail reads deduplicate within, but not across, locales")
    func deduplicatesMovieDetailWithinLocale() async throws {
        let (sut, client, _) = makeSUT()
        await client.setDelay(nanoseconds: 150_000_000)

        async let englishFirst = sut.getMovieDetail(id: 1, contentLocale: .english, policy: .refresh)
        async let englishSecond = sut.getMovieDetail(id: 1, contentLocale: .english, policy: .refresh)
        async let spanish = sut.getMovieDetail(id: 1, contentLocale: .spanish, policy: .refresh)

        let first = try await englishFirst
        let second = try await englishSecond
        let third = try await spanish

        #expect(first.value.title == "Movie A")
        #expect(second.value.title == "Movie A")
        #expect(third.value.title == "Película A")
        #expect(await client.detailCallCount == 2)
        #expect(await Set(client.requestedLocales) == Set(MovieContentLocale.allCases))
    }

    @Test("empty localized title falls back to nonempty original title")
    func originalTitleFallback() async throws {
        let (sut, client, _) = makeSUT()
        await client.useEmptyLocalizedTitle()

        let result = try await sut.getMovieDetail(
            id: 1, contentLocale: .spanish, policy: .refresh
        )

        #expect(result.value.title == "Movie A")
    }

    @Test("Home metadata and Detail share the same locale-scoped movie title")
    func homeAndDetailTitleCoherence() async throws {
        let (repository, client, _) = makeSUT()
        let display = try await GetMovieDisplayMetadata(repository: repository).execute(
            movieID: 1, contentLocale: .spanish
        )
        let detail = try await GetMovieDetail(repository: repository).execute(
            id: 1, policy: .returnCacheElseLoad, contentLocale: .spanish
        )

        #expect(display.title == detail.value.movie.title)
        #expect(display.title == "Película A")
        #expect(await client.requestedLocales == [.spanish])
    }

    @Test("offline metadata read uses a cached value only for the matching locale")
    func offlineMatchingLocaleCache() async throws {
        let (repository, client, _) = makeSUT()
        _ = try await repository.getMovieDetail(
            id: 1, contentLocale: .spanish, policy: .returnCacheElseLoad
        )
        await client.failDetailRequests()

        let spanish = try await repository.getMovieDetail(
            id: 1, contentLocale: .spanish, policy: .returnCacheElseLoad
        )
        #expect(spanish.value.title == "Película A")
        await #expect(throws: MovieRepositoryTestError.self) {
            _ = try await repository.getMovieDetail(
                id: 1, contentLocale: .english, policy: .returnCacheElseLoad
            )
        }
    }
}

private actor TestCacheStore: CacheStore {
    private struct AnyCacheEntry {
        let value: Any
        let storedAt: Date
        let expiresAt: Date
    }

    private var entries: [String: AnyCacheEntry] = [:]

    func get<Value: Sendable>(
        for key: CacheKey,
        as type: Value.Type
    ) async -> CacheEntry<Value>? {
        guard let entry = entries[key.rawValue], let value = entry.value as? Value else {
            return nil
        }
        return CacheEntry(value: value, storedAt: entry.storedAt, expiresAt: entry.expiresAt)
    }

    func set(
        value: some Sendable,
        for key: CacheKey,
        ttl: TimeInterval
    ) async {
        let now = Date()
        let entry = AnyCacheEntry(value: value, storedAt: now, expiresAt: now.addingTimeInterval(ttl))
        entries[key.rawValue] = entry
    }

    func remove(for key: CacheKey) async {
        entries.removeValue(forKey: key.rawValue)
    }

    func seed(
        value: some Sendable,
        for key: CacheKey,
        expiresAt: Date,
        storedAt: Date = Date()
    ) async {
        let entry = AnyCacheEntry(value: value, storedAt: storedAt, expiresAt: expiresAt)
        entries[key.rawValue] = entry
    }
}

private actor MockMovieCatalogClient: MovieCatalogClient {
    private(set) var topRatedCallCount = 0
    private(set) var topRatedContentLocales: [MovieContentLocale] = []
    private(set) var detailCallCount = 0
    private(set) var similarContentLocales: [MovieContentLocale] = []
    private(set) var creditsCallCount = 0
    private(set) var requestedLocales: [MovieContentLocale] = []
    private var emptyLocalizedTitle = false
    private var detailsUnavailable = false
    private var delay: UInt64 = 0

    func setDelay(nanoseconds: UInt64) async {
        delay = nanoseconds
    }

    func useEmptyLocalizedTitle() {
        emptyLocalizedTitle = true
    }

    func failDetailRequests() {
        detailsUnavailable = true
    }

    func getTopRated(page: Int, contentLocale: MovieContentLocale) async throws -> MovieListResponseDTO {
        topRatedCallCount += 1
        topRatedContentLocales.append(contentLocale)
        try await sleepIfNeeded()
        return TestFixtures.topRatedDTO
    }

    func getMovieDetail(id: Int) async throws -> MovieDetailDTO {
        try await getMovieDetail(id: id, contentLocale: .english)
    }

    func getMovieDetail(id _: Int, contentLocale: MovieContentLocale) async throws -> MovieDetailDTO {
        detailCallCount += 1
        requestedLocales.append(contentLocale)
        try await sleepIfNeeded()
        if detailsUnavailable { throw MovieRepositoryTestError.unavailable }
        return TestFixtures.detailDTO(
            title: emptyLocalizedTitle ? "  " : (contentLocale == .spanish ? "Película A" : "Movie A")
        )
    }

    func getSimilarMovies(
        id: Int,
        page: Int,
        contentLocale: MovieContentLocale
    ) async throws -> MovieListResponseDTO {
        similarContentLocales.append(contentLocale)
        try await sleepIfNeeded()
        return TestFixtures.topRatedDTO
    }

    func searchMovies(
        query: String,
        page: Int,
        contentLocale _: MovieContentLocale
    ) async throws -> SearchResponseDTO {
        SearchResponseDTO(page: 1, results: [], totalPages: 0, totalResults: 0)
    }

    func getMovieCredits(id: Int) async throws -> CreditsResponseDTO {
        creditsCallCount += 1
        try await sleepIfNeeded()
        return TestFixtures.creditsDTO
    }

    private func sleepIfNeeded() async throws {
        if delay > 0 {
            try await Task.sleep(nanoseconds: delay)
        }
    }
}

private enum MovieRepositoryTestError: Error {
    case unavailable
}

private enum TestFixtures {
    nonisolated static let movieSummaryA = MovieSummary(
        id: 1,
        title: "Movie A",
        posterPath: "/posterA.jpg",
        releaseYear: 2023,
        rating: 8.1
    )

    nonisolated static let movieSummaryB = MovieSummary(
        id: 2,
        title: "Movie B",
        posterPath: "/posterB.jpg",
        releaseYear: 2022,
        rating: 7.4
    )

    nonisolated static let topRatedPage = MoviePage(
        page: 1,
        totalPages: 2,
        movies: [movieSummaryA, movieSummaryB]
    )

    nonisolated static let topRatedDTO = MovieListResponseDTO(
        page: 1,
        results: [
            MovieListItemDTO(
                adult: false,
                backdropPath: nil,
                genreIds: [18],
                id: 1,
                originalLanguage: "en",
                originalTitle: "Movie A",
                overview: "Overview A",
                popularity: 1.0,
                posterPath: "/posterA.jpg",
                releaseDate: "2023-06-01",
                title: "Movie A",
                video: false,
                voteAverage: 8.1,
                voteCount: 1200
            ),
            MovieListItemDTO(
                adult: false,
                backdropPath: nil,
                genreIds: [18],
                id: 2,
                originalLanguage: "en",
                originalTitle: "Movie B",
                overview: "Overview B",
                popularity: 1.0,
                posterPath: "/posterB.jpg",
                releaseDate: "2022-04-01",
                title: "Movie B",
                video: false,
                voteAverage: 7.4,
                voteCount: 800
            ),
        ],
        totalPages: 2,
        totalResults: 20
    )

    nonisolated static func detailDTO(title: String = "Movie A") -> MovieDetailDTO {
        MovieDetailDTO(
            adult: false,
            backdropPath: "/backdrop.jpg",
            budget: nil,
            genres: [GenreDTO(id: 18, name: "Drama")],
            homepage: nil,
            id: 1,
            imdbId: nil,
            originalLanguage: "en",
            originalTitle: "Movie A",
            overview: "Overview A",
            popularity: nil,
            posterPath: "/posterA.jpg",
            releaseDate: "2023-06-01",
            revenue: nil,
            runtime: 120,
            status: nil,
            tagline: nil,
            title: title,
            video: false,
            voteAverage: 8.1,
            voteCount: 1200
        )
    }

    nonisolated static let creditsDTO = CreditsResponseDTO(
        id: 1,
        cast: [
            CastMemberDTO(
                adult: nil,
                gender: nil,
                id: 10,
                knownForDepartment: nil,
                name: "Actor 1",
                originalName: nil,
                popularity: nil,
                profilePath: nil,
                castId: nil,
                character: "Hero",
                creditId: "credit-1",
                order: 0
            ),
        ],
        crew: [
            CrewMemberDTO(
                adult: nil,
                gender: nil,
                id: 20,
                knownForDepartment: nil,
                name: "Director 1",
                originalName: nil,
                popularity: nil,
                profilePath: nil,
                creditId: "credit-2",
                department: "Directing",
                job: "Director"
            ),
        ]
    )
}
