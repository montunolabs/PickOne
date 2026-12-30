@testable import PickOne
import Testing

@Suite("Taste model")
struct TasteModelTests {
    @Test("one liked horror movie outweighs several disliked ones")
    func likingAGenreIsStrongerThanDislikingSomeOfIt() throws {
        let model = model([
            TasteTestFixtures.evidence(1, .likeIt, [.horror]),
            TasteTestFixtures.evidence(2, .didNotLikeIt, [.horror]),
            TasteTestFixtures.evidence(3, .didNotLikeIt, [.horror]),
        ])

        #expect(try #require(model.affinity(for: .horror)) > 0)
    }

    @Test("one disliked movie never rejects its genre")
    func singleDislikeIsBounded() throws {
        let model = model([TasteTestFixtures.evidence(1, .didNotLikeIt, [.horror])])

        #expect(try #require(model.affinity(for: .horror)) == TasteModel.singleDislikeFloor)
    }

    @Test("disliking a badly rated movie says little about its genre")
    func badMoviesAreWeakEvidence() throws {
        let badMovies = model([
            TasteTestFixtures.evidence(1, .didNotLikeIt, [.horror], voteAverage: 4.5),
            TasteTestFixtures.evidence(2, .didNotLikeIt, [.horror], voteAverage: 5),
        ])
        let goodMovies = model([
            TasteTestFixtures.evidence(1, .didNotLikeIt, [.horror], voteAverage: 7.5),
            TasteTestFixtures.evidence(2, .didNotLikeIt, [.horror], voteAverage: 8),
        ])

        #expect(
            try #require(badMovies.affinity(for: .horror)) > #require(goodMovies.affinity(for: .horror))
        )
    }

    @Test("a genre without rated movies is unknown, not neutral")
    func unratedGenreIsUnknown() {
        let model = model([TasteTestFixtures.evidence(1, .loveIt, [.drama])])

        #expect(model.affinity(for: .horror) == nil)
    }

    @Test("not having seen a movie is not evidence")
    func unseenMoviesAreIgnored() {
        let model = model([TasteTestFixtures.evidence(1, .haveNotSeenIt, [.drama])])

        #expect(model.affinity(for: .drama) == nil)
        #expect(model.confidence == 0)
    }

    @Test("focus needs a repeated genre in at least three liked movies")
    func focusNeedsRepetition() {
        let model = model([
            TasteTestFixtures.evidence(1, .loveIt, [.horror]),
            TasteTestFixtures.evidence(2, .loveIt, [.horror]),
            TasteTestFixtures.evidence(3, .likeIt, [.drama]),
        ])

        #expect(model.focus(on: .horror) > 0.9)
        #expect(model.focus(on: .drama) == 0)
    }

    @Test("evidence order does not change the model")
    func orderIndependence() {
        let evidence = [
            TasteTestFixtures.evidence(1, .loveIt, [.horror, .thriller]),
            TasteTestFixtures.evidence(2, .didNotLikeIt, [.horror, .comedy]),
            TasteTestFixtures.evidence(3, .likeIt, [.thriller, .drama]),
        ]
        let forward = model(evidence)
        let reversed = model(evidence.reversed())

        #expect(forward.preferredGenres == reversed.preferredGenres)
        #expect(forward.affinity(for: .horror) == reversed.affinity(for: .horror))
    }

    private func model(_ evidence: [TasteReactionEvidence]) -> TasteModel {
        TasteModel(profile: TasteProfile(evidence: evidence))
    }
}
