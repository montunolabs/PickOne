@testable import PickOne
import Testing

@Suite("Movie feedback answer")
struct MovieFeedbackAnswerTests {
    @Test("a reaction wins over watched, and watched over not interested")
    func strongestAnswer() {
        #expect(answer(reaction: .loveIt, isWatched: true) == "Loved it")
        #expect(answer(isWatched: true) == "Watched")
        #expect(answer(isNotInterested: true) == "Not interested")
    }

    @Test("a saved movie without feedback still asks")
    func savedMovieHasNoAnswer() {
        #expect(answer(isInWatchlist: true) == nil)
    }

    private func answer(
        reaction: MovieReaction? = nil,
        isWatched: Bool = false,
        isNotInterested: Bool = false,
        isInWatchlist: Bool = false
    ) -> String? {
        MovieFeedbackPresentationModel(
            reaction: reaction,
            isWatched: isWatched,
            isNotInterested: isNotInterested,
            isInWatchlist: isInWatchlist
        ).answer?.title
    }
}
