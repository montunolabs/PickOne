import Foundation
@testable import PickOne
import Synchronization
import Testing

@Suite("Release window")
struct ReleaseWindowTests {
    private static let now = Date(timeIntervalSince1970: 1_798_286_400) // 2026-12-26 12:00 UTC

    @Test("Each window accepts the whole cutoff year and rejects older or unknown years")
    func cutoffYears() throws {
        for (window, year) in [
            (ReleaseWindow.lastTwoYears, 2024),
            (.lastFiveYears, 2021),
            (.lastTenYears, 2016),
        ] {
            let cutoff = try #require(window.cutoff(asOf: Self.now))
            #expect(cutoff == ReleaseCutoff(year: year, month: 12, day: 26))
            #expect(cutoff.allows(releaseYear: year))
            #expect(!cutoff.allows(releaseYear: year - 1))
            #expect(!cutoff.allows(releaseYear: nil))
        }
        #expect(ReleaseWindow.anyTime.cutoff(asOf: Self.now) == nil)
    }

    @Test("The stored window survives a new repository and defaults to two years")
    func persistsSelection() throws {
        let suiteName = "ReleaseWindowTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        #expect(UserDefaultsReleaseWindowRepository(suiteName: suiteName).releaseWindow() == .lastTwoYears)
        UserDefaultsReleaseWindowRepository(suiteName: suiteName).save(.anyTime)
        #expect(UserDefaultsReleaseWindowRepository(suiteName: suiteName).releaseWindow() == .anyTime)
        defaults.set("unknown", forKey: UserDefaultsReleaseWindowRepository.storageKey)
        #expect(UserDefaultsReleaseWindowRepository(suiteName: suiteName).releaseWindow() == .lastTwoYears)
    }

    @MainActor
    @Test("Selecting a window in Settings saves it")
    func selectionIsSaved() {
        let repository = InMemoryReleaseWindowRepository(.lastTwoYears)
        let sut = ReleaseWindowViewModel(repository: repository)

        sut.select(.lastFiveYears)

        #expect(sut.selection == .lastFiveYears)
        #expect(repository.releaseWindow() == .lastFiveYears)
    }

    @Test("Home drops older and undated movies but keeps saved ones")
    func homeKeepsOnlyRecentOrSavedMovies() async throws {
        let result = try await makeCoordinator(
            candidates: [
                CoordinatorTestFixtures.candidate(10, releaseYear: 1981),
                CoordinatorTestFixtures.candidate(20, releaseYear: nil),
                CoordinatorTestFixtures.candidate(30, releaseYear: 2025),
                CoordinatorTestFixtures.candidate(40, releaseYear: 1994),
            ],
            savedMovieIDs: [40],
            stored: .absent,
            window: InMemoryReleaseWindowRepository(.lastTwoYears)
        ).load()

        #expect(Set(movieIDs(result)) == [30, 40])
    }

    @Test("Narrowing the window replaces a stored set that contains older movies")
    func narrowingReplacesStoredSet() async throws {
        let window = InMemoryReleaseWindowRepository(.anyTime)
        let store = CoordinatorDecisionSetRepository(loadResult: .absent)
        let sut = try makeCoordinator(
            candidates: [
                CoordinatorTestFixtures.candidate(10, releaseYear: 1981),
                CoordinatorTestFixtures.candidate(30, releaseYear: 2025),
            ],
            store: store,
            window: window
        )
        let first = try await sut.load()
        #expect(Set(movieIDs(first)) == [10, 30])

        window.save(.lastTwoYears)
        let second = try await makeCoordinator(
            candidates: [
                CoordinatorTestFixtures.candidate(10, releaseYear: 1981),
                CoordinatorTestFixtures.candidate(50, releaseYear: 2026),
            ],
            stored: .available(#require(snapshot(first)).decisionSet),
            window: window
        ).load()

        #expect(!movieIDs(second).contains(10))
        #expect(movieIDs(second).contains(50))
    }

    private func snapshot(_ result: ThreeForTonightResult) -> ThreeForTonightSnapshot? {
        switch result {
            case let .usable(snapshot): snapshot
            case let .exhausted(exhausted): exhausted.snapshot
            case let .retryableFailure(_, retained): retained
        }
    }

    private func movieIDs(_ result: ThreeForTonightResult) -> [Int] {
        snapshot(result)?.decisionSet.recommendations.map(\.display.movieID) ?? []
    }

    private func makeCoordinator(
        candidates: [DecisionCandidateSeed],
        savedMovieIDs: [Int] = [],
        stored: DecisionSetLoadResult = .absent,
        store: CoordinatorDecisionSetRepository? = nil,
        window: InMemoryReleaseWindowRepository
    ) throws -> ThreeForTonightCoordinator {
        let movieIDs = [10, 20, 30, 40, 50]
        return try CoordinatorTestFixtures.makeCoordinator(
            candidateRepository: CoordinatorCandidateRepository(candidatesByPage: [1: candidates]),
            availabilityRepository: CoordinatorAvailabilityRepository(
                evidenceByMovieID: Dictionary(uniqueKeysWithValues: movieIDs.map {
                    ($0, CoordinatorTestFixtures.evidence($0))
                })
            ),
            decisionSetRepository: store ?? CoordinatorDecisionSetRepository(loadResult: stored),
            movieRepository: CoordinatorMovieRepository(
                movies: Dictionary(uniqueKeysWithValues: movieIDs.map {
                    ($0, CoordinatorTestFixtures.movie($0))
                })
            ),
            viewerMovieStates: savedMovieIDs.map { movieID in
                try ViewerMovieState(
                    movieID: movieID,
                    displayMetadata: MovieFeedbackMetadata(
                        title: "Movie \(movieID)", releaseYear: 1994, posterPath: nil
                    ),
                    watchState: .unwatched,
                    preference: nil,
                    watchlistIntent: WatchlistIntent(addedAt: .distantPast),
                    stateChangedAt: .distantPast
                )
            },
            releaseWindowRepository: window,
            clock: FixedDecisionSetClock(date: Self.now)
        )
    }
}

private struct FixedDecisionSetClock: DecisionSetClock {
    let date: Date

    func now() -> Date {
        date
    }
}

private final class InMemoryReleaseWindowRepository: ReleaseWindowRepository {
    private let value: Mutex<ReleaseWindow>

    init(_ releaseWindow: ReleaseWindow) {
        value = Mutex(releaseWindow)
    }

    func releaseWindow() -> ReleaseWindow {
        value.withLock { $0 }
    }

    func save(_ releaseWindow: ReleaseWindow) {
        value.withLock { $0 = releaseWindow }
    }
}
