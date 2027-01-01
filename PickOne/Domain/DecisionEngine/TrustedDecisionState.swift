import Foundation

enum TrustedDecisionStateLoadError: Error, Equatable, Sendable {
    case profileUnavailable
    case viewerStateUnavailable
    case inputsChanged
}

struct TrustedDecisionState: Equatable, Sendable {
    let profile: ViewerProfile
    let viewerMovieState: ViewerMovieStateSnapshot
    let releaseWindow: ReleaseWindow
    let mood: TonightMood?
    /// True once too few recent movies fit the mood and older ones count too.
    private(set) var searchesEarlierReleases = false
    private let releaseCutoffs: [ReleaseCutoff?]

    init(
        profile: ViewerProfile,
        viewerMovieState: ViewerMovieStateSnapshot,
        releaseWindow: ReleaseWindow = .anyTime,
        mood: TonightMood? = nil,
        asOf date: Date = Date()
    ) {
        self.profile = profile
        self.viewerMovieState = viewerMovieState
        self.releaseWindow = releaseWindow
        self.mood = mood
        releaseCutoffs = mood?.releaseCutoffs(window: releaseWindow, asOf: date)
            ?? [releaseWindow.cutoff(asOf: date)]
    }

    var releaseCutoff: ReleaseCutoff? {
        (searchesEarlierReleases ? releaseCutoffs.last : releaseCutoffs.first).flatMap(\.self)
    }

    /// The same state with the wider release limit, or `nil` without one.
    func searchingEarlierReleases() -> TrustedDecisionState? {
        guard !searchesEarlierReleases, releaseCutoffs.count > 1 else { return nil }
        var state = self
        state.searchesEarlierReleases = true
        return state
    }

    var snapshotID: ViewerStateSnapshotID {
        viewerMovieState.id
    }

    var recommendationSuppressionEpochID: RecommendationSuppressionEpochID {
        viewerMovieState.recommendationSuppressionEpochID
    }

    var reactions: [Int: MovieReaction] {
        ViewerMovieStateProjections.reactions(from: viewerMovieState)
    }

    var recommendationExcludedMovieIDs: Set<Int> {
        ViewerMovieStateProjections.recommendationExcludedMovieIDs(
            from: viewerMovieState
        )
    }

    var savedUnwatchedMovieIDs: Set<Int> {
        Set(ViewerMovieStateProjections.watchlist(from: viewerMovieState).map(\.movieID))
    }

    /// Saving a movie is an explicit choice, so the release window never hides it.
    func acceptsRelease(ofMovieID movieID: Int, releaseYear: Int?) -> Bool {
        guard let releaseCutoff else { return true }
        return releaseCutoff.allows(releaseYear: releaseYear)
            || savedUnwatchedMovieIDs.contains(movieID)
    }

    func accepts(_ seed: DecisionCandidateSeed) -> Bool {
        guard let mood else {
            return acceptsRelease(ofMovieID: seed.movieID, releaseYear: seed.releaseYear)
        }
        guard mood.acceptsGenres(Set(seed.genres.map(\.id))), mood.acceptsRuntime(seed.runtime) else {
            return false
        }
        // Saving an old movie does not make it a new release.
        return mood == .newRelease
            ? releaseCutoff?.allows(releaseDate: seed.releaseDate) ?? true
            : acceptsRelease(ofMovieID: seed.movieID, releaseYear: seed.releaseYear)
    }

    /// A stored movie carries only its release year.
    func accepts(_ display: DecisionDisplaySnapshot) -> Bool {
        guard let mood else {
            return acceptsRelease(ofMovieID: display.movieID, releaseYear: display.releaseYear)
        }
        guard
            mood.acceptsGenres(Set(display.genres.map(\.id))),
            mood.acceptsRuntime(display.runtimeMinutes)
        else {
            return false
        }
        return mood == .newRelease
            ? releaseCutoff?.allows(releaseYear: display.releaseYear) ?? true
            : acceptsRelease(ofMovieID: display.movieID, releaseYear: display.releaseYear)
    }
}

protocol TrustedDecisionStateLoading: Sendable {
    func load() async throws -> TrustedDecisionState
    func matches(snapshotID: ViewerStateSnapshotID) async -> Bool
}

struct LoadTrustedDecisionState: TrustedDecisionStateLoading, Sendable {
    private let viewerProfileRepository: any ViewerProfileRepository
    private let viewerMovieStateRepository: any ViewerMovieStateRepository
    private let releaseWindowRepository: (any ReleaseWindowRepository)?
    private let tonightMoodRepository: (any TonightMoodRepository)?
    private let clock: any DecisionSetClock

    init(
        viewerProfileRepository: any ViewerProfileRepository,
        viewerMovieStateRepository: any ViewerMovieStateRepository,
        releaseWindowRepository: (any ReleaseWindowRepository)? = nil,
        tonightMoodRepository: (any TonightMoodRepository)? = nil,
        clock: any DecisionSetClock = SystemDecisionSetClock()
    ) {
        self.viewerProfileRepository = viewerProfileRepository
        self.viewerMovieStateRepository = viewerMovieStateRepository
        self.releaseWindowRepository = releaseWindowRepository
        self.tonightMoodRepository = tonightMoodRepository
        self.clock = clock
    }

    func load() async throws -> TrustedDecisionState {
        let snapshotBefore = try await loadViewerMovieState()
        guard case let .completed(profile, _) = await viewerProfileRepository.loadState() else {
            throw TrustedDecisionStateLoadError.profileUnavailable
        }
        let snapshotAfter = try await loadViewerMovieState()
        guard snapshotBefore.id == snapshotAfter.id else {
            throw TrustedDecisionStateLoadError.inputsChanged
        }
        let now = clock.now()
        return TrustedDecisionState(
            profile: profile,
            viewerMovieState: snapshotAfter,
            releaseWindow: releaseWindowRepository?.releaseWindow() ?? .anyTime,
            mood: tonightMoodRepository?.mood(asOf: now),
            asOf: now
        )
    }

    func matches(snapshotID: ViewerStateSnapshotID) async -> Bool {
        guard let snapshot = try? await viewerMovieStateRepository.snapshot() else {
            return false
        }
        return snapshot.id == snapshotID
    }

    private func loadViewerMovieState() async throws -> ViewerMovieStateSnapshot {
        do {
            return try await viewerMovieStateRepository.snapshot()
        } catch {
            throw TrustedDecisionStateLoadError.viewerStateUnavailable
        }
    }
}
