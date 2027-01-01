import Foundation
@testable import PickOne

enum CoordinatorTestFixtures {
    static func makeCoordinator(
        profile: ViewerProfile = sparseProfile(),
        candidateRepository: any DecisionCandidateRepository,
        availabilityRepository: CoordinatorAvailabilityRepository,
        decisionSetRepository: CoordinatorDecisionSetRepository,
        movieRepository: CoordinatorMovieRepository = CoordinatorMovieRepository(),
        snapshotID: ViewerStateSnapshotID = CoordinatorViewerMovieStateRepository.defaultSnapshotID,
        viewerMovieStates: [ViewerMovieState] = [],
        releaseWindowRepository: (any ReleaseWindowRepository)? = nil,
        tonightMoodRepository: (any TonightMoodRepository)? = nil,
        clock: any DecisionSetClock = SystemDecisionSetClock(),
        diagnosticsSink: any RecommendationGenerationDiagnosticsSink =
            NoOpRecommendationDiagnosticsSink(),
        themeRepository: any MovieThemeRepository = ThemeRepositoryStub()
    ) -> ThreeForTonightCoordinator {
        let profileRepository = CoordinatorProfileRepository(profile: profile)
        let viewerMovieStateRepository = CoordinatorViewerMovieStateRepository(
            snapshotID: snapshotID,
            states: viewerMovieStates
        )
        return ThreeForTonightCoordinator(
            viewerProfileRepository: profileRepository,
            viewerMovieStateRepository: viewerMovieStateRepository,
            releaseWindowRepository: releaseWindowRepository,
            tonightMoodRepository: tonightMoodRepository,
            decisionSetRepository: decisionSetRepository,
            inputAssembler: AssembleDecisionEngineInput(
                candidateRepository: candidateRepository,
                movieRepository: movieRepository,
                availabilityRepository: availabilityRepository,
                themeRepository: themeRepository
            ),
            movieRepository: movieRepository,
            availabilityRepository: availabilityRepository,
            signer: StableDecisionCycleSigner(),
            clock: clock,
            diagnosticsSink: diagnosticsSink
        )
    }

    static func sparseProfile() -> ViewerProfile {
        ViewerProfile(
            profileSchemaVersion: ViewerProfile.currentSchemaVersion,
            catalogID: .spainHouseholdV1,
            region: .spain,
            selectedServices: [.netflix],
            reactions: [:]
        )
    }

    static func envelope(
        currentMovieIDs: [Int],
        shownMovieIDs: Set<Int>? = nil,
        profile: ViewerProfile = sparseProfile(),
        primaryEvidence: RecommendationPrimaryEvidence = .sparseQuality
    ) throws -> PersistedDecisionSet {
        let signature = try StableDecisionCycleSigner().signature(for: DecisionCycleIdentity(
            engineModelVersion: .current,
            profile: profile
        ))
        let roles: [DecisionRole] = [.safeChoice, .stretchChoice, .discoveryChoice]
        let recommendations = try currentMovieIDs.enumerated().map { index, movieID in
            try recommendation(
                movieID: movieID,
                role: roles[index],
                primaryEvidence: primaryEvidence
            )
        }
        return try PersistedDecisionSet(
            id: UUID(),
            generatedAt: Date(timeIntervalSince1970: 1000),
            engineModelVersion: .current,
            cycle: DecisionCycle(
                id: UUID(),
                identitySignature: signature,
                shownMovieIDs: shownMovieIDs ?? Set(currentMovieIDs)
            ),
            sourceViewerStateSnapshotID: CoordinatorViewerMovieStateRepository.defaultSnapshotID,
            region: profile.region,
            selectedProviderIDs: profile.selectedServices.map(\.providerID),
            recommendations: recommendations
        )
    }

    static func candidate(_ movieID: Int) throws -> DecisionCandidateSeed {
        try candidate(movieID, releaseYear: 2024)
    }

    static func candidate(_ movieID: Int, releaseYear: Int?) throws -> DecisionCandidateSeed {
        guard let candidate = DecisionCandidateSeed(
            movieID: movieID,
            localizedTitle: "Movie \(movieID)",
            posterPath: nil,
            backdropPath: nil,
            genres: [DecisionGenre(id: 18, name: "Drama")],
            releaseYear: releaseYear,
            voteAverage: 8.5,
            voteCount: 20000
        ) else {
            throw CoordinatorTestError.unavailable
        }
        return candidate
    }

    static func movie(_ movieID: Int) -> Movie {
        Movie(
            id: movieID,
            title: "Movie \(movieID)",
            originalTitle: "Movie \(movieID)",
            overview: "Overview",
            releaseDate: Date(timeIntervalSince1970: 1_704_067_200),
            runtime: 100,
            rating: 8.5,
            voteCount: 20000,
            posterPath: nil,
            backdropPath: nil,
            genres: [Genre(id: 18, name: "Drama")],
            tagline: nil
        )
    }

    static func evidence(_ movieID: Int) -> VerifiedAvailabilityEvidence {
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

    static func watchedState(_ movieID: Int) throws -> ViewerMovieState {
        try ViewerMovieState(
            movieID: movieID,
            displayMetadata: MovieFeedbackMetadata(
                title: "Movie \(movieID)",
                releaseYear: 2024,
                posterPath: nil
            ),
            watchState: .watched,
            preference: nil,
            watchlistIntent: nil,
            stateChangedAt: Date(timeIntervalSince1970: 3000)
        )
    }

    private static func recommendation(
        movieID: Int,
        role: DecisionRole,
        primaryEvidence: RecommendationPrimaryEvidence
    ) throws -> PersistedDecisionRecommendation {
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
        return try PersistedDecisionRecommendation(
            role: role,
            evidence: RecommendationEvidence(primary: primaryEvidence, diversity: nil),
            display: display,
            availability: DecisionAvailabilitySnapshot(
                matchingProviders: [provider],
                verifiedAt: Date(timeIntervalSince1970: 2000),
                regionalWatchURL: URL(string: "https://www.themoviedb.org/movie/\(movieID)/watch")
            )
        )
    }
}
