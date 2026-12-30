import Foundation
@testable import PickOne
import Synchronization
import Testing

@Suite("Three for Tonight coordinator")
struct ThreeForTonightCoordinatorTests {
    @Test("matching envelope relaunches without candidate or availability requests")
    func matchingEnvelopeRelaunchesWithoutNetwork() async throws {
        let profile = sparseProfile()
        let envelope = try emptyEnvelope(profile: profile)
        let candidateRepository = CoordinatorCandidateRepository()
        let availabilityRepository = CoordinatorAvailabilityRepository()
        let decisionSetRepository = CoordinatorDecisionSetRepository(loadResult: .available(envelope))
        let sut = makeCoordinator(
            profile: profile,
            candidateRepository: candidateRepository,
            availabilityRepository: availabilityRepository,
            decisionSetRepository: decisionSetRepository
        )

        let result = try await sut.load()

        #expect(result == .usable(ThreeForTonightSnapshot(
            decisionSet: envelope,
            savedMovieIDs: []
        )))
        #expect(await candidateRepository.requestedPages.isEmpty)
        #expect(await availabilityRepository.requestedMovieIDs.isEmpty)
        #expect(await decisionSetRepository.replacements.isEmpty)
    }

    @Test("a set from an older engine model is replaced and its movies are not repeated")
    func olderModelIsReplaced() async throws {
        let profile = sparseProfile()
        let signature = try StableDecisionCycleSigner().signature(
            for: DecisionCycleIdentity(engineModelVersion: .genresAndEra, profile: profile)
        )
        let current = try CoordinatorTestFixtures.envelope(currentMovieIDs: [10])
        let older = try PersistedDecisionSet(
            id: current.id,
            generatedAt: current.generatedAt,
            engineModelVersion: .genresAndEra,
            cycle: DecisionCycle(id: UUID(), identitySignature: signature, shownMovieIDs: [10]),
            sourceViewerStateSnapshotID: current.sourceViewerStateSnapshotID,
            region: current.region,
            selectedProviderIDs: current.selectedProviderIDs,
            recommendations: current.recommendations
        )
        let movieIDs = [10, 20, 21, 22]
        let sut = try CoordinatorTestFixtures.makeCoordinator(
            candidateRepository: CoordinatorCandidateRepository(
                candidatesByPage: [1: movieIDs.map(CoordinatorTestFixtures.candidate)]
            ),
            availabilityRepository: CoordinatorAvailabilityRepository(
                evidenceByMovieID: Dictionary(uniqueKeysWithValues: movieIDs.map {
                    ($0, CoordinatorTestFixtures.evidence($0))
                })
            ),
            decisionSetRepository: CoordinatorDecisionSetRepository(loadResult: .available(older)),
            movieRepository: CoordinatorMovieRepository(movies: Dictionary(
                uniqueKeysWithValues: movieIDs.map { ($0, CoordinatorTestFixtures.movie($0)) }
            ))
        )

        guard case let .usable(snapshot) = try await sut.load() else {
            Issue.record("Expected a new set")
            return
        }

        #expect(snapshot.decisionSet.engineModelVersion == .current)
        #expect(Set(snapshot.decisionSet.recommendations.map(\.display.movieID)) == [20, 21, 22])
    }

    @Test("initial generation stops at an empty page and persists partial exhaustion")
    func initialGenerationPersistsWinner() async throws {
        let profile = sparseProfile()
        let candidate = try #require(DecisionCandidateSeed(
            movieID: 10,
            localizedTitle: "Winner",
            posterPath: "/poster.jpg",
            backdropPath: nil,
            genres: [DecisionGenre(id: 18, name: "Drama")],
            releaseYear: 2024,
            voteAverage: 8.5,
            voteCount: 20000
        ))
        let candidateRepository = CoordinatorCandidateRepository(
            candidatesByPage: [1: [candidate]]
        )
        let evidence = verifiedEvidence(movieID: 10)
        let availabilityRepository = CoordinatorAvailabilityRepository(
            evidenceByMovieID: [10: evidence]
        )
        let decisionSetRepository = CoordinatorDecisionSetRepository(loadResult: .absent)
        let movieRepository = CoordinatorMovieRepository(movies: [
            10: movie(id: 10, title: "Hydrated title", runtime: 112),
        ])
        let sut = makeCoordinator(
            profile: profile,
            candidateRepository: candidateRepository,
            availabilityRepository: availabilityRepository,
            decisionSetRepository: decisionSetRepository,
            movieRepository: movieRepository
        )

        let result = try await sut.load()
        guard let snapshot = result.snapshot else {
            Issue.record("Expected a generated snapshot")
            return
        }

        #expect(await candidateRepository.requestedPages == [1, 2])
        #expect(snapshot.decisionSet.outcome.isExhausted)
        #expect(await decisionSetRepository.replacements == [snapshot.decisionSet])
        #expect(snapshot.decisionSet.recommendations.map(\.display.movieID) == [10])
        #expect(snapshot.decisionSet.recommendations.first?.display.localizedTitle == "Winner")
        #expect(snapshot.decisionSet.recommendations.first?.display.runtimeMinutes == 112)
        #expect(snapshot.decisionSet.cycle.shownMovieIDs == [10])
    }

    @Test("refresh failure retains a matching usable set and does not advance history")
    func refreshFailureRetainsSet() async throws {
        let profile = sparseProfile()
        let envelope = try emptyEnvelope(profile: profile, shownMovieIDs: [10, 20])
        let candidateRepository = CoordinatorCandidateRepository(error: .unavailable)
        let decisionSetRepository = CoordinatorDecisionSetRepository(loadResult: .available(envelope))
        let sut = makeCoordinator(
            profile: profile,
            candidateRepository: candidateRepository,
            availabilityRepository: CoordinatorAvailabilityRepository(),
            decisionSetRepository: decisionSetRepository
        )

        let result = try await sut.refresh()

        #expect(result == .retryableFailure(
            reason: .generationUnavailable,
            retained: ThreeForTonightSnapshot(decisionSet: envelope, savedMovieIDs: [])
        ))
        #expect(await decisionSetRepository.replacements.isEmpty)
        #expect(await decisionSetRepository.inFlightPublicationCount == 0)
    }

    @Test("quarantined recovery replaces only the recommendation envelope")
    func quarantinedRecoveryReplacesEnvelope() async throws {
        let profile = sparseProfile()
        let candidateRepository = CoordinatorCandidateRepository()
        let decisionSetRepository = CoordinatorDecisionSetRepository(
            loadResult: .recovery(.corruptData)
        )
        let sut = makeCoordinator(
            profile: profile,
            candidateRepository: candidateRepository,
            availabilityRepository: CoordinatorAvailabilityRepository(),
            decisionSetRepository: decisionSetRepository
        )

        let result = try await sut.load()

        guard let snapshot = result.snapshot else {
            Issue.record("Expected successful empty recovery")
            return
        }
        #expect(snapshot.decisionSet.outcome.isExhausted)
        #expect(snapshot.decisionSet.recommendations.isEmpty)
        #expect(await decisionSetRepository.replacements == [snapshot.decisionSet])
    }

    @Test("refresh excludes complete shown history and appends only new winners")
    func refreshPreservesShownHistory() async throws {
        let profile = sparseProfile()
        let envelope = try emptyEnvelope(profile: profile, shownMovieIDs: [10])
        let candidates = try [10, 20].map { movieID in
            try #require(DecisionCandidateSeed(
                movieID: movieID,
                localizedTitle: "Movie \(movieID)",
                posterPath: nil,
                backdropPath: nil,
                genres: [DecisionGenre(id: 18, name: "Drama")],
                releaseYear: 2024,
                voteAverage: 8.5,
                voteCount: 20000
            ))
        }
        let candidateRepository = CoordinatorCandidateRepository(
            candidatesByPage: [1: candidates]
        )
        let availabilityRepository = CoordinatorAvailabilityRepository(
            evidenceByMovieID: [20: verifiedEvidence(movieID: 20)]
        )
        let decisionSetRepository = CoordinatorDecisionSetRepository(
            loadResult: .available(envelope)
        )
        let sut = makeCoordinator(
            profile: profile,
            candidateRepository: candidateRepository,
            availabilityRepository: availabilityRepository,
            decisionSetRepository: decisionSetRepository,
            movieRepository: CoordinatorMovieRepository(movies: [
                20: movie(id: 20, title: "Movie 20", runtime: nil),
            ])
        )

        let result = try await sut.refresh()
        guard let snapshot = result.snapshot else {
            Issue.record("Expected a refreshed snapshot")
            return
        }

        #expect(snapshot.decisionSet.recommendations.map(\.display.movieID) == [20])
        #expect(snapshot.decisionSet.cycle.id == envelope.cycle.id)
        #expect(snapshot.decisionSet.cycle.shownMovieIDs == [10, 20])
        #expect(await Set(availabilityRepository.requestedMovieIDs) == [10, 20])
    }

    @Test("persistence failure retains the previous set without advancing storage")
    func persistenceFailureRetainsPreviousSet() async throws {
        let profile = sparseProfile()
        let envelope = try emptyEnvelope(profile: profile, shownMovieIDs: [10])
        let candidate = try #require(DecisionCandidateSeed(
            movieID: 20,
            localizedTitle: "Replacement",
            posterPath: nil,
            backdropPath: nil,
            genres: [DecisionGenre(id: 18, name: "Drama")],
            releaseYear: 2024,
            voteAverage: 8.5,
            voteCount: 20000
        ))
        let decisionSetRepository = CoordinatorDecisionSetRepository(
            loadResult: .available(envelope),
            replaceError: .unavailable
        )
        let sut = makeCoordinator(
            profile: profile,
            candidateRepository: CoordinatorCandidateRepository(
                candidatesByPage: [1: [candidate]]
            ),
            availabilityRepository: CoordinatorAvailabilityRepository(
                evidenceByMovieID: [20: verifiedEvidence(movieID: 20)]
            ),
            decisionSetRepository: decisionSetRepository,
            movieRepository: CoordinatorMovieRepository(movies: [
                20: movie(id: 20, title: "Replacement", runtime: 100),
            ])
        )

        let result = try await sut.refresh()

        #expect(result == .retryableFailure(
            reason: .persistenceFailed,
            retained: ThreeForTonightSnapshot(decisionSet: envelope, savedMovieIDs: [])
        ))
        #expect(await decisionSetRepository.replacements.isEmpty)
    }

    @Test("repository read and quarantine failures block recovery")
    func unsafeRecoveryStateDoesNotGenerate() async throws {
        let profile = sparseProfile()
        for reason in [DecisionSetRecoveryReason.loadFailed, .quarantineFailed] {
            let candidates = CoordinatorCandidateRepository()
            let sut = makeCoordinator(
                profile: profile,
                candidateRepository: candidates,
                availabilityRepository: CoordinatorAvailabilityRepository(),
                decisionSetRepository: CoordinatorDecisionSetRepository(
                    loadResult: .recovery(reason)
                )
            )

            #expect(try await sut.load() == .retryableFailure(
                reason: .recoveryFailed,
                retained: nil
            ))
            #expect(await candidates.requestedPages.isEmpty)
        }
    }

    @Test("a newer request cancels a generation before persistence")
    func newerRequestSupersedesOlderWork() async throws {
        let candidates = CoordinatorCandidateRepository(delay: .milliseconds(20))
        let decisionSetRepository = CoordinatorDecisionSetRepository(loadResult: .absent)
        let sut = makeCoordinator(
            profile: sparseProfile(),
            candidateRepository: candidates,
            availabilityRepository: CoordinatorAvailabilityRepository(),
            decisionSetRepository: decisionSetRepository
        )
        let first = Task { try await sut.load() }
        while await candidates.requestedPages.isEmpty {
            await Task.yield()
        }

        let second = try await sut.load()

        await #expect(throws: CancellationError.self) {
            _ = try await first.value
        }
        guard second.snapshot != nil else {
            Issue.record("Expected the newer operation to publish")
            return
        }
        #expect(await decisionSetRepository.replacements.count == 1)
    }

    @Test("load repairs a newly watched member without resetting cycle history")
    func loadRepairsWatchedMember() async throws {
        let profile = sparseProfile()
        let envelope = try envelopeWithRecommendation(movieID: 10, profile: profile)
        let replacement = try #require(DecisionCandidateSeed(
            movieID: 20,
            localizedTitle: "Replacement",
            posterPath: nil,
            backdropPath: nil,
            genres: [DecisionGenre(id: 18, name: "Drama")],
            releaseYear: 2024,
            voteAverage: 8.5,
            voteCount: 20000
        ))
        let watchedState = try CoordinatorTestFixtures.watchedState(10)
        let availability = CoordinatorAvailabilityRepository(
            evidenceByMovieID: [
                10: verifiedEvidence(movieID: 10),
                20: verifiedEvidence(movieID: 20),
            ]
        )
        let decisionSets = CoordinatorDecisionSetRepository(loadResult: .available(envelope))
        let sut = makeCoordinator(
            profile: profile,
            candidateRepository: CoordinatorCandidateRepository(
                candidatesByPage: [1: [replacement]]
            ),
            availabilityRepository: availability,
            decisionSetRepository: decisionSets,
            movieRepository: CoordinatorMovieRepository(movies: [
                10: movie(id: 10, title: "Watched", runtime: 100),
                20: movie(id: 20, title: "Replacement", runtime: 110),
            ]),
            viewerMovieStates: [watchedState]
        )

        let result = try await sut.load()
        guard let snapshot = result.snapshot else {
            Issue.record("Expected a repaired snapshot")
            return
        }

        #expect(snapshot.decisionSet.recommendations.map(\.display.movieID) == [20])
        #expect(snapshot.decisionSet.cycle.id == envelope.cycle.id)
        #expect(snapshot.decisionSet.cycle.shownMovieIDs == [10, 20])
        #expect(await decisionSets.replacements == [snapshot.decisionSet])
    }
}

private extension ThreeForTonightResult {
    var snapshot: ThreeForTonightSnapshot? {
        switch self {
            case let .usable(snapshot): snapshot
            case let .exhausted(exhaustion): exhaustion.snapshot
            case .retryableFailure: nil
        }
    }
}

private extension PersistedDecisionSetOutcome {
    var isExhausted: Bool {
        if case .exhausted = self { return true }
        return false
    }
}

private extension ThreeForTonightCoordinatorTests {
    private func makeCoordinator(
        profile: ViewerProfile,
        candidateRepository: CoordinatorCandidateRepository,
        availabilityRepository: CoordinatorAvailabilityRepository,
        decisionSetRepository: CoordinatorDecisionSetRepository,
        movieRepository: CoordinatorMovieRepository = CoordinatorMovieRepository(),
        viewerMovieStates: [ViewerMovieState] = []
    ) -> ThreeForTonightCoordinator {
        let profileRepository = CoordinatorProfileRepository(profile: profile)
        return ThreeForTonightCoordinator(
            viewerProfileRepository: profileRepository,
            viewerMovieStateRepository: CoordinatorViewerMovieStateRepository(
                states: viewerMovieStates
            ),
            decisionSetRepository: decisionSetRepository,
            inputAssembler: AssembleDecisionEngineInput(
                candidateRepository: candidateRepository,
                movieRepository: movieRepository,
                availabilityRepository: availabilityRepository,
                themeRepository: ThemeRepositoryStub()
            ),
            movieRepository: movieRepository,
            availabilityRepository: availabilityRepository,
            signer: StableDecisionCycleSigner()
        )
    }

    private func sparseProfile() -> ViewerProfile {
        ViewerProfile(
            profileSchemaVersion: ViewerProfile.currentSchemaVersion,
            catalogID: .spainHouseholdV1,
            region: .spain,
            selectedServices: [.netflix],
            reactions: [:]
        )
    }

    private func emptyEnvelope(
        profile: ViewerProfile,
        shownMovieIDs: Set<Int> = [],
        sourceSnapshotID: ViewerStateSnapshotID = CoordinatorViewerMovieStateRepository.defaultSnapshotID
    ) throws -> PersistedDecisionSet {
        let signature = try StableDecisionCycleSigner().signature(for: DecisionCycleIdentity(
            engineModelVersion: .current,
            profile: profile
        ))
        return try PersistedDecisionSet(
            id: UUID(),
            generatedAt: Date(timeIntervalSince1970: 1000),
            engineModelVersion: .current,
            cycle: DecisionCycle(
                id: UUID(),
                identitySignature: signature,
                shownMovieIDs: shownMovieIDs
            ),
            sourceViewerStateSnapshotID: sourceSnapshotID,
            region: profile.region,
            selectedProviderIDs: profile.selectedServices.map(\.providerID),
            recommendations: []
        )
    }

    private func envelopeWithRecommendation(
        movieID: Int,
        profile: ViewerProfile
    ) throws -> PersistedDecisionSet {
        let signature = try StableDecisionCycleSigner().signature(for: DecisionCycleIdentity(
            engineModelVersion: .current,
            profile: profile
        ))
        let display = try DecisionDisplaySnapshot(
            movieID: movieID,
            localizedTitle: "Movie \(movieID)",
            posterPath: nil,
            backdropPath: nil,
            runtimeMinutes: 100,
            releaseYear: 2024,
            genres: [DecisionGenre(id: 18, name: "Drama")]
        )
        let provider = try DecisionProviderSnapshot(
            providerID: StreamingService.netflix.providerID,
            name: StreamingService.netflix.name,
            logoPath: "/netflix.jpg",
            productOrder: StreamingService.netflix.productOrder
        )
        let recommendation = try PersistedDecisionRecommendation(
            role: .safeChoice,
            evidence: RecommendationEvidence(primary: .sparseQuality, diversity: nil),
            display: display,
            availability: DecisionAvailabilitySnapshot(
                matchingProviders: [provider],
                verifiedAt: Date(timeIntervalSince1970: 2000),
                regionalWatchURL: URL(string: "https://www.themoviedb.org/movie/\(movieID)/watch")
            )
        )
        return try PersistedDecisionSet(
            id: UUID(),
            generatedAt: Date(timeIntervalSince1970: 1000),
            engineModelVersion: .current,
            cycle: DecisionCycle(
                id: UUID(),
                identitySignature: signature,
                shownMovieIDs: [movieID]
            ),
            sourceViewerStateSnapshotID: CoordinatorViewerMovieStateRepository.defaultSnapshotID,
            region: profile.region,
            selectedProviderIDs: profile.selectedServices.map(\.providerID),
            recommendations: [recommendation]
        )
    }

    private func verifiedEvidence(movieID: Int) -> VerifiedAvailabilityEvidence {
        VerifiedAvailabilityEvidence(
            regionalEvidence: RegionalAvailabilityEvidence(
                movieID: movieID,
                region: .spain,
                watchURL: "https://www.themoviedb.org/movie/\(movieID)/watch",
                flatrate: [ProviderOfferEvidence(
                    providerID: StreamingService.netflix.providerID,
                    sourceName: StreamingService.netflix.name,
                    logoPath: "/netflix.jpg"
                )],
                rent: [],
                buy: [],
                ads: [],
                free: []
            ),
            verifiedAt: Date(timeIntervalSince1970: 2000)
        )
    }

    private func movie(id: Int, title: String, runtime: Int?) -> Movie {
        Movie(
            id: id,
            title: title,
            originalTitle: title,
            overview: "Overview",
            releaseDate: Date(timeIntervalSince1970: 1_704_067_200),
            runtime: runtime,
            rating: 8.5,
            voteCount: 20000,
            posterPath: "/detail-poster.jpg",
            backdropPath: nil,
            genres: [Genre(id: 18, name: "Drama")],
            tagline: nil
        )
    }
}
