import Foundation
import Observation

/// What the viewer already told PickOne about the movies on screen, and a
/// direct way to rate one without opening its detail.
@MainActor
@Observable
final class MovieMarksModel {
    private let getViewerMovieStates: any GetViewerMovieStatesUseCase
    private let updateViewerMovieState: any UpdateViewerMovieStateUseCase
    @ObservationIgnored private var activeLoadID = UUID()

    private(set) var marks: [Int: MovieFeedbackPresentationModel] = [:]
    private(set) var isSaving = false

    init(
        getViewerMovieStates: any GetViewerMovieStatesUseCase,
        updateViewerMovieState: any UpdateViewerMovieStateUseCase
    ) {
        self.getViewerMovieStates = getViewerMovieStates
        self.updateViewerMovieState = updateViewerMovieState
    }

    /// Marks only decorate a list, so a failed read keeps the last known ones.
    func load() async {
        let loadID = UUID()
        activeLoadID = loadID
        guard let states = try? await getViewerMovieStates.execute(), activeLoadID == loadID else { return }
        marks = states.mapValues { MovieFeedbackPresentationMapper.map(state: $0) }
    }

    /// Returns the change to report, or throws when nothing was saved.
    func apply(
        _ action: ViewerMovieStateTransition.Action,
        movieID: Int,
        metadata: MovieFeedbackMetadata
    ) async throws -> DecisionViewerStateChange? {
        guard !isSaving else { return nil }
        isSaving = true
        defer { isSaving = false }
        let change = try await updateViewerMovieState.execute(
            transition: ViewerMovieStateTransition(movieID: movieID, action: action),
            metadata: metadata
        )
        // A read that started before this change would bring back old marks.
        activeLoadID = UUID()
        marks[movieID] = change.state.map { MovieFeedbackPresentationMapper.map(state: $0) }
        guard change.impact != .none else { return nil }
        return DecisionViewerStateChange(
            movieID: movieID,
            impact: change.impact,
            snapshotID: change.snapshotID
        )
    }
}
