import Foundation
@testable import PickOne
import Testing

@MainActor
struct MovieMarksModelTests {
    @Test func ratingUpdatesTheMarkAndReportsTheChange() async throws {
        let state = try Self.state(reaction: .loveIt)
        let model = MovieMarksModel(
            getViewerMovieStates: StubMovieStates(states: [:]),
            updateViewerMovieState: RecordingFeedbackUpdate(outcomes: [
                .change(ViewerMovieStateChange(
                    state: state,
                    impact: .tasteChanged,
                    snapshotID: ViewerStateSnapshotID(rawValue: UUID())
                )),
            ])
        )

        let change = try await model.apply(
            .assignReaction(.loveIt),
            movieID: 7,
            metadata: state.displayMetadata
        )

        #expect(model.marks[7]?.reaction == .loveIt)
        #expect(change?.movieID == 7)
        #expect(change?.impact == .tasteChanged)
        #expect(!model.isSaving)
    }

    @Test func failedRatingKeepsTheMark() async throws {
        let state = try Self.state(reaction: .likeIt)
        let model = MovieMarksModel(
            getViewerMovieStates: StubMovieStates(states: [7: state]),
            updateViewerMovieState: RecordingFeedbackUpdate(outcomes: [.failure])
        )
        await model.load()

        await #expect(throws: FeedbackTestError.failed) {
            try await model.apply(.assignReaction(.loveIt), movieID: 7, metadata: state.displayMetadata)
        }

        #expect(model.marks[7]?.reaction == .likeIt)
        #expect(!model.isSaving)
    }

    private static func state(reaction: MovieReaction) throws -> ViewerMovieState {
        try ViewerMovieState(
            movieID: 7,
            displayMetadata: MovieFeedbackMetadata(title: "Movie", releaseYear: 2025, posterPath: nil),
            watchState: .watched,
            preference: .reaction(reaction),
            watchlistIntent: nil,
            stateChangedAt: Date(timeIntervalSince1970: 1)
        )
    }
}

private struct StubMovieStates: GetViewerMovieStatesUseCase {
    let states: [Int: ViewerMovieState]

    func execute() async throws -> [Int: ViewerMovieState] {
        states
    }
}
