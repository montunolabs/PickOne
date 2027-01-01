import Foundation
@testable import PickOne
import Testing

@Suite("Home recommendations for tonight's mood")
struct TonightMoodCoordinatorTests {
    private static let now = Date(timeIntervalSince1970: 1_798_286_400) // 2026-12-26 12:00 UTC

    @Test("Only movies of the chosen mood are recommended, saved ones included")
    func filtersByMood() async throws {
        let result = try await makeCoordinator(
            [
                .init(10, "2026-01-10", [27]), .init(20, "2026-02-10", [35]),
                .init(30, "2026-03-10", [27, 53]), .init(40, "2026-04-10", [18]),
                .init(50, "2026-05-10", [27]),
            ],
            savedMovieIDs: [40],
            mood: .scare
        ).load()

        #expect(Set(movieIDs(result)) == [10, 30, 50])
        #expect(set(result)?.includesEarlierReleases == false)
    }

    @Test("Too few recent movies widens the search to other years and keeps that set")
    func widensYears() async throws {
        let movies: [CatalogMovie] = [
            .init(10, "2026-01-10", [35]), .init(20, "2010-02-10", [35]), .init(30, "1999-03-10", [35]),
        ]
        let store = CoordinatorDecisionSetRepository(loadResult: .absent)
        let first = try await makeCoordinator(movies, mood: .laugh, store: store).load()
        #expect(Set(movieIDs(first)) == [10, 20, 30])
        #expect(set(first)?.includesEarlierReleases == true)

        let second = try await makeCoordinator(movies, mood: .laugh, store: store).load()
        #expect(set(second)?.id == set(first)?.id, "Older movies of a widened set are not replaced")
        #expect(await store.replacements.count == 1)
    }

    @Test("Without a mood the release window is never widened")
    func noMoodKeepsWindow() async throws {
        let result = try await makeCoordinator(
            [.init(10, "2026-01-10", [35]), .init(20, "2010-02-10", [35])], mood: nil
        ).load()

        #expect(movieIDs(result) == [10])
        #expect(set(result)?.includesEarlierReleases == false)
    }

    @Test("New releases are from the last six months")
    func newReleases() async throws {
        let result = try await makeCoordinator(
            [
                .init(10, "2026-07-01", [18]), .init(20, "2026-09-10", [35]),
                .init(30, "2026-12-01", [27]), .init(40, "2026-05-30", [18]),
            ],
            mood: .newRelease
        ).load()

        #expect(Set(movieIDs(result)) == [10, 20, 30])
        #expect(set(result)?.includesEarlierReleases == false)
    }

    @Test("Few new releases reach back one year, never further")
    func newReleasesUpToOneYear() async throws {
        let result = try await makeCoordinator(
            [
                .init(10, "2026-09-10", [18]), .init(20, "2026-02-10", [35]),
                .init(30, "2025-12-27", [27]), .init(40, "2025-12-01", [18]),
            ],
            savedMovieIDs: [40],
            mood: .newRelease
        ).load()

        #expect(Set(movieIDs(result)) == [10, 20, 30])
        #expect(set(result)?.includesEarlierReleases == true)
    }

    @Test("No new releases gives an empty result")
    func noNewReleases() async throws {
        let result = try await makeCoordinator([.init(10, "2020-09-10", [18])], mood: .newRelease).load()

        guard case let .exhausted(exhaustion) = result else {
            Issue.record("Expected no recommendations, got \(result)")
            return
        }
        #expect(exhaustion.snapshot.decisionSet.recommendations.isEmpty)
    }

    @Test("Short checks the real running time of each movie")
    func shortUsesRealRuntime() async throws {
        let result = try await makeCoordinator(
            [
                .init(10, "2026-01-10", [18], runtime: 95), .init(20, "2026-02-10", [18], runtime: 131),
                .init(30, "2026-03-10", [18], runtime: nil), .init(40, "2026-04-10", [18], runtime: 99),
                .init(50, "2026-05-10", [18], runtime: 80),
            ],
            mood: .short
        ).load()

        #expect(Set(movieIDs(result)) == [10, 40, 50])
    }

    @Test("Changing the mood replaces the set; nothing from the old one stays")
    func changingMood() async throws {
        let movies: [CatalogMovie] = [
            .init(10, "2026-01-10", [35]), .init(20, "2026-02-10", [35]),
            .init(30, "2026-03-10", [35]), .init(40, "2026-04-10", [27]),
        ]
        let store = CoordinatorDecisionSetRepository(loadResult: .absent)
        _ = try await makeCoordinator(movies, mood: .laugh, store: store).load()

        let scary = try await makeCoordinator(movies, mood: .scare, store: store).load()
        #expect(movieIDs(scary) == [40])

        let none = try await makeCoordinator(movies, mood: .romance, store: store).load()
        #expect(movieIDs(none).isEmpty, "A romance set must not keep the horror movie")
    }

    private func set(_ result: ThreeForTonightResult) -> PersistedDecisionSet? {
        switch result {
            case let .usable(snapshot): snapshot.decisionSet
            case let .exhausted(exhausted): exhausted.snapshot.decisionSet
            case let .retryableFailure(_, retained): retained?.decisionSet
        }
    }

    private func movieIDs(_ result: ThreeForTonightResult) -> [Int] {
        set(result)?.recommendations.map(\.display.movieID) ?? []
    }

    private func makeCoordinator(
        _ movies: [CatalogMovie],
        savedMovieIDs: [Int] = [],
        mood: TonightMood?,
        store: CoordinatorDecisionSetRepository = CoordinatorDecisionSetRepository(loadResult: .absent)
    ) throws -> ThreeForTonightCoordinator {
        try CoordinatorTestFixtures.makeCoordinator(
            candidateRepository: CatalogRepository(movies: movies),
            availabilityRepository: CoordinatorAvailabilityRepository(
                evidenceByMovieID: Dictionary(uniqueKeysWithValues: movies.map {
                    ($0.id, CoordinatorTestFixtures.evidence($0.id))
                })
            ),
            decisionSetRepository: store,
            movieRepository: CoordinatorMovieRepository(
                movies: Dictionary(uniqueKeysWithValues: movies.map { ($0.id, $0.movie) })
            ),
            viewerMovieStates: savedMovieIDs.map { movieID in
                try ViewerMovieState(
                    movieID: movieID,
                    displayMetadata: MovieFeedbackMetadata(
                        title: "Movie \(movieID)", releaseYear: 2026, posterPath: nil
                    ),
                    watchState: .unwatched,
                    preference: nil,
                    watchlistIntent: WatchlistIntent(addedAt: .distantPast),
                    stateChangedAt: .distantPast
                )
            },
            releaseWindowRepository: FixedReleaseWindowRepository(),
            tonightMoodRepository: FixedTonightMoodRepository(mood: mood),
            clock: FixedMoodClock(date: Self.now)
        )
    }
}

private struct CatalogMovie: Sendable {
    let id: Int
    let releaseDate: Date
    let genreIDs: [Int]
    let runtime: Int?

    init(_ id: Int, _ releaseDate: String, _ genreIDs: [Int], runtime: Int? = 110) {
        self.id = id
        self.releaseDate = (try? Date(releaseDate, strategy: .iso8601.year().month().day())) ?? .distantPast
        self.genreIDs = genreIDs
        self.runtime = runtime
    }

    var movie: Movie {
        Movie(
            id: id,
            title: "Movie \(id)",
            originalTitle: "Movie \(id)",
            overview: "Overview",
            releaseDate: releaseDate,
            runtime: runtime,
            rating: 8.5,
            voteCount: 20000,
            posterPath: nil,
            backdropPath: nil,
            genres: genreIDs.map { Genre(id: $0, name: "Genre \($0)") },
            tagline: nil
        )
    }
}

/// Applies only the release cutoff, as Discover does. The mood stays with the
/// domain, which must not rely on the catalog for it.
private struct CatalogRepository: DecisionCandidateRepository {
    let movies: [CatalogMovie]

    func discoverPage(_ page: Int, context: DecisionCandidateContext) -> [DecisionCandidateSeed] {
        guard page == 1 else { return [] }
        return movies
            .filter { context.releaseCutoff?.allows(releaseDate: $0.releaseDate) ?? true }
            .compactMap { movie in
                DecisionCandidateSeed(
                    movieID: movie.id,
                    localizedTitle: "Movie \(movie.id)",
                    posterPath: nil,
                    backdropPath: nil,
                    genres: Set(movie.genreIDs.map { DecisionGenre(id: $0) }),
                    releaseYear: Calendar(identifier: .gregorian).component(.year, from: movie.releaseDate),
                    releaseDate: movie.releaseDate,
                    voteAverage: 8.5,
                    voteCount: 20000
                )
            }
    }

    func discover(_: DecisionCandidateQuery, context _: DecisionCandidateContext) -> [DecisionCandidateSeed] {
        []
    }
}

private struct FixedReleaseWindowRepository: ReleaseWindowRepository {
    func releaseWindow() -> ReleaseWindow {
        .lastTwoYears
    }

    func save(_: ReleaseWindow) {}
}

private struct FixedTonightMoodRepository: TonightMoodRepository {
    let mood: TonightMood?

    func mood(asOf _: Date) -> TonightMood? {
        mood
    }

    func save(_: TonightMood?, at _: Date) {}
}

private struct FixedMoodClock: DecisionSetClock {
    let date: Date

    func now() -> Date {
        date
    }
}
