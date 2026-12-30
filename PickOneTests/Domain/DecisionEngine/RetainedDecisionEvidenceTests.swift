import Foundation
@testable import PickOne
import Testing

@Suite("Retained Decision evidence")
struct RetainedDecisionEvidenceTests {
    @Test("good ratings stay a valid reason however many movies were rated")
    func qualityRemainsValid() throws {
        let source = try CoordinatorTestFixtures.envelope(currentMovieIDs: [10])
        let trusted = try trustedState(reactions: [
            101: .loveIt,
            102: .likeIt,
            103: .didNotLikeIt,
        ])

        let retained = try #require(
            try ThreeForTonightSnapshotFactory.safeRetainedSnapshot(
                source,
                trustedState: trusted,
                currentCycleSignature: signature(for: trusted)
            )
        )

        #expect(retained.decisionSet.recommendations.map(\.display.movieID) == [10])
    }

    private func trustedState(
        reactions: [Int: MovieReaction]
    ) throws -> TrustedDecisionState {
        let states = try reactions.map { movieID, reaction in
            try ViewerMovieState(
                movieID: movieID,
                displayMetadata: MovieFeedbackMetadata(
                    title: "Movie \(movieID)",
                    releaseYear: 2024,
                    posterPath: nil
                ),
                watchState: .watched,
                preference: .reaction(reaction),
                watchlistIntent: nil,
                stateChangedAt: .distantPast
            )
        }
        return try TrustedDecisionState(
            profile: CoordinatorTestFixtures.sparseProfile(),
            viewerMovieState: ViewerMovieStateSnapshot(
                id: ViewerStateSnapshotID(rawValue: UUID()),
                states: states
            )
        )
    }

    private func signature(
        for trusted: TrustedDecisionState
    ) throws -> DecisionCycleSignature {
        try StableDecisionCycleSigner().signature(for: DecisionCycleIdentity(
            engineModelVersion: .current,
            profile: trusted.profile,
            reactions: trusted.reactions
        ))
    }
}
