import Foundation
@testable import PickOne
import Testing

@Suite("Watchlist recall")
struct WatchlistRecallTests {
    @Test("a saved movie missing from Discover competes for the set")
    func savedMovieOutsideDiscoverIsRecommended() async throws {
        let candidates = try CoordinatorCandidateRepository(
            candidatesByPage: discoverPages([10, 11, 12])
        )
        let sut = try makeSUT(
            savedMovieIDs: [500],
            availableMovieIDs: [10, 11, 12, 500],
            candidates: candidates
        )

        guard case let .usable(snapshot) = try await sut.load() else {
            Issue.record("Expected a complete set")
            return
        }

        #expect(movieIDs(in: snapshot).count == 3)
        #expect(movieIDs(in: snapshot).contains(500))
        #expect(await candidates.requestedPages == Array(1 ... 6))
    }

    @Test("saved movies fill the set when Discover returns nothing")
    func savedMoviesFillEmptyDiscover() async throws {
        let sut = try makeSUT(
            savedMovieIDs: [500, 501, 502],
            availableMovieIDs: [500, 501, 502],
            candidates: CoordinatorCandidateRepository()
        )

        guard case let .usable(snapshot) = try await sut.load() else {
            Issue.record("Expected a complete set")
            return
        }

        #expect(movieIDs(in: snapshot) == [500, 501, 502])
    }

    @Test("a saved movie returned by Discover is verified and recalled once")
    func savedMovieInDiscoverIsNotDuplicated() async throws {
        let availability = availabilityRepository([10, 11, 12])
        let sut = try makeSUT(
            savedMovieIDs: [10],
            availability: availability,
            candidates: CoordinatorCandidateRepository(
                candidatesByPage: discoverPages([10, 11, 12])
            )
        )

        guard case let .usable(snapshot) = try await sut.load() else {
            Issue.record("Expected a complete set")
            return
        }

        #expect(movieIDs(in: snapshot) == [10, 11, 12])
        #expect(await availability.requestedMovieIDs.count(where: { $0 == 10 }) == 1)
    }

    @Test("a saved movie outside the selected services stays ineligible")
    func unavailableSavedMovieIsNotRecommended() async throws {
        let sut = try makeSUT(
            savedMovieIDs: [500],
            availableMovieIDs: [10, 11, 12],
            candidates: CoordinatorCandidateRepository(
                candidatesByPage: discoverPages([10, 11, 12])
            )
        )

        guard case let .usable(snapshot) = try await sut.load() else {
            Issue.record("Expected a complete set")
            return
        }

        #expect(movieIDs(in: snapshot) == [10, 11, 12])
    }

    @Test("a refresh does not offer the visible saved movie again")
    func refreshExcludesVisibleSavedMovie() async throws {
        let source = try CoordinatorTestFixtures.envelope(currentMovieIDs: [500, 11, 12])
        let sut = try makeSUT(
            savedMovieIDs: [500],
            availableMovieIDs: [11, 12, 20, 21, 22, 500],
            candidates: CoordinatorCandidateRepository(
                candidatesByPage: discoverPages([20, 21, 22])
            ),
            loadResult: .available(source)
        )

        guard case let .usable(snapshot) = try await sut.refresh() else {
            Issue.record("Expected a complete replacement set")
            return
        }

        #expect(movieIDs(in: snapshot) == [20, 21, 22])
    }

    @Test(
        "an unresolved saved movie never blocks a complete set",
        arguments: [UnresolvedSource.availability, .metadata]
    )
    func unresolvedSavedMovieKeepsCompleteSet(source: UnresolvedSource) async throws {
        let sut = try makeSUT(
            unresolved: source,
            discoverMovieIDs: [10, 11, 12]
        )

        guard case let .usable(snapshot) = try await sut.load() else {
            Issue.record("Expected a complete set")
            return
        }

        #expect(movieIDs(in: snapshot) == [10, 11, 12])
    }

    @Test(
        "an unresolved saved movie makes a partial set retryable, not exhausted",
        arguments: [UnresolvedSource.availability, .metadata]
    )
    func unresolvedSavedMoviePreventsExhaustion(source: UnresolvedSource) async throws {
        let sut = try makeSUT(unresolved: source, discoverMovieIDs: [10])

        guard case .retryableFailure = try await sut.load() else {
            Issue.record("Expected a retryable failure")
            return
        }
    }
}

enum UnresolvedSource: Sendable {
    case availability
    case metadata
}

private func makeSUT(
    savedMovieIDs: [Int],
    availableMovieIDs: [Int],
    candidates: CoordinatorCandidateRepository,
    loadResult: DecisionSetLoadResult = .absent
) throws -> ThreeForTonightCoordinator {
    try makeSUT(
        savedMovieIDs: savedMovieIDs,
        availability: availabilityRepository(availableMovieIDs),
        candidates: candidates,
        loadResult: loadResult
    )
}

private func makeSUT(
    unresolved source: UnresolvedSource,
    discoverMovieIDs: [Int]
) throws -> ThreeForTonightCoordinator {
    let candidates = try CoordinatorCandidateRepository(
        candidatesByPage: discoverPages(discoverMovieIDs)
    )
    switch source {
        case .availability:
            return try makeSUT(
                savedMovieIDs: [500],
                availability: availabilityRepository(discoverMovieIDs, failing: [500]),
                candidates: candidates
            )
        case .metadata:
            return try makeSUT(
                savedMovieIDs: [500],
                availability: availabilityRepository(discoverMovieIDs + [500]),
                candidates: candidates,
                unavailableMetadataIDs: [500]
            )
    }
}

private func makeSUT(
    savedMovieIDs: [Int],
    availability: CoordinatorAvailabilityRepository,
    candidates: CoordinatorCandidateRepository,
    loadResult: DecisionSetLoadResult = .absent,
    unavailableMetadataIDs: Set<Int> = []
) throws -> ThreeForTonightCoordinator {
    let knownMovieIDs = Set(10 ... 30).union(savedMovieIDs)
        .subtracting(unavailableMetadataIDs)
    return try CoordinatorTestFixtures.makeCoordinator(
        candidateRepository: candidates,
        availabilityRepository: availability,
        decisionSetRepository: CoordinatorDecisionSetRepository(loadResult: loadResult),
        movieRepository: CoordinatorMovieRepository(movies: Dictionary(
            uniqueKeysWithValues: knownMovieIDs.map {
                ($0, CoordinatorTestFixtures.movie($0))
            }
        )),
        viewerMovieStates: savedMovieIDs.map(savedState)
    )
}

private func discoverPages(
    _ movieIDs: [Int]
) throws -> [Int: [DecisionCandidateSeed]] {
    let page = try movieIDs.map(CoordinatorTestFixtures.candidate)
    return Dictionary(uniqueKeysWithValues: (1 ... 6).map { ($0, page) })
}

private func availabilityRepository(
    _ movieIDs: [Int],
    failing failingMovieIDs: Set<Int> = []
) -> CoordinatorAvailabilityRepository {
    CoordinatorAvailabilityRepository(
        evidenceByMovieID: Dictionary(uniqueKeysWithValues: movieIDs.map {
            ($0, CoordinatorTestFixtures.evidence($0))
        }),
        failingMovieIDs: failingMovieIDs
    )
}

private func savedState(_ movieID: Int) throws -> ViewerMovieState {
    try ViewerMovieState(
        movieID: movieID,
        displayMetadata: MovieFeedbackMetadata(
            title: "Movie \(movieID)",
            releaseYear: 2024,
            posterPath: nil
        ),
        watchState: .unwatched,
        preference: nil,
        watchlistIntent: WatchlistIntent(addedAt: .distantPast),
        stateChangedAt: .distantPast
    )
}

private func movieIDs(in snapshot: ThreeForTonightSnapshot) -> Set<Int> {
    Set(snapshot.decisionSet.recommendations.map(\.display.movieID))
}
