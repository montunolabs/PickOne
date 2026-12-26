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
    let releaseCutoff: ReleaseCutoff?

    init(
        profile: ViewerProfile,
        viewerMovieState: ViewerMovieStateSnapshot,
        releaseWindow: ReleaseWindow = .anyTime,
        asOf date: Date = Date()
    ) {
        self.profile = profile
        self.viewerMovieState = viewerMovieState
        self.releaseWindow = releaseWindow
        releaseCutoff = releaseWindow.cutoff(asOf: date)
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
}

protocol TrustedDecisionStateLoading: Sendable {
    func load() async throws -> TrustedDecisionState
    func matches(snapshotID: ViewerStateSnapshotID) async -> Bool
}

struct LoadTrustedDecisionState: TrustedDecisionStateLoading, Sendable {
    private let viewerProfileRepository: any ViewerProfileRepository
    private let viewerMovieStateRepository: any ViewerMovieStateRepository
    private let releaseWindowRepository: (any ReleaseWindowRepository)?
    private let clock: any DecisionSetClock

    init(
        viewerProfileRepository: any ViewerProfileRepository,
        viewerMovieStateRepository: any ViewerMovieStateRepository,
        releaseWindowRepository: (any ReleaseWindowRepository)? = nil,
        clock: any DecisionSetClock = SystemDecisionSetClock()
    ) {
        self.viewerProfileRepository = viewerProfileRepository
        self.viewerMovieStateRepository = viewerMovieStateRepository
        self.releaseWindowRepository = releaseWindowRepository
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
        return TrustedDecisionState(
            profile: profile,
            viewerMovieState: snapshotAfter,
            releaseWindow: releaseWindowRepository?.releaseWindow() ?? .anyTime,
            asOf: clock.now()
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
