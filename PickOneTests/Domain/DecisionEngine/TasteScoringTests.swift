@testable import PickOne
import Testing

@Suite("Taste scoring")
struct TasteScoringTests {
    @Test("a rejected genre is never recommended, unless the viewer saved the movie")
    func rejectedGenre() throws {
        let evidence = [
            TasteTestFixtures.evidence(1, .didNotLikeIt, [.horror], voteAverage: 8),
            TasteTestFixtures.evidence(2, .didNotLikeIt, [.horror], voteAverage: 8),
            TasteTestFixtures.evidence(3, .loveIt, [.drama]),
        ]
        let horror = try TasteTestFixtures.candidate(10, [.horror, .drama])

        #expect(TasteTestFixtures.score(horror, with: evidence) == nil)
        #expect(TasteTestFixtures.score(horror, with: evidence, isSaved: true) != nil)
    }

    @Test("a genre the viewer asks for tonight counts even when they rejected it")
    func requestedGenre() throws {
        let evidence = [
            TasteTestFixtures.evidence(1, .didNotLikeIt, [.horror], voteAverage: 8),
            TasteTestFixtures.evidence(2, .didNotLikeIt, [.horror], voteAverage: 8),
            TasteTestFixtures.evidence(3, .loveIt, [.drama]),
        ]
        let horror = try TasteTestFixtures.candidate(10, [.horror, .drama], rating: 6.4)
        let input = DecisionEngineInput(
            profile: TasteProfile(evidence: evidence),
            candidates: [horror],
            recommendationExcludedMovieIDs: [],
            savedUnwatchedMovieIDs: [],
            currentCycleShownMovieIDs: [],
            mood: .scare
        )

        #expect(TasteTestFixtures.score(horror, with: evidence) == nil)
        let ranked = try #require(TasteDecisionEngine().rankedCandidates(from: input).first)
        #expect(ranked.score.unprovenGenreCount == 0)
    }

    @Test("a movie that only fits the mood says so instead of claiming good ratings")
    func moodReason() throws {
        let input = try DecisionEngineInput(
            profile: TasteProfile(evidence: []),
            candidates: [TasteTestFixtures.candidate(10, [.horror], rating: 6.2)],
            recommendationExcludedMovieIDs: [],
            savedUnwatchedMovieIDs: [],
            currentCycleShownMovieIDs: [],
            mood: .scare
        )

        #expect(TasteDecisionEngine().rankedCandidates(from: input).map(\.primaryEvidence) == [.tonightMood])
    }

    @Test("a genre nobody asked about lowers the score but does not hide the movie")
    func unprovenGenre() throws {
        let evidence = [TasteTestFixtures.evidence(1, .loveIt, [.thriller])]
        let thriller = try TasteTestFixtures.candidate(10, [.thriller])
        let horror = try TasteTestFixtures.candidate(11, [.thriller, .horror])
        let known = try #require(TasteTestFixtures.score(thriller, with: evidence))
        let unproven = try #require(TasteTestFixtures.score(horror, with: evidence))

        #expect(known.unprovenGenreCount == 0)
        #expect(unproven.unprovenGenreCount == 1)
        #expect(!unproven.isSafe)
        #expect(known.rank > unproven.rank)
    }

    @Test("shared themes separate movies of the same genre")
    func themesRefineGenres() throws {
        let evidence = [TasteTestFixtures.evidence(
            1, .loveIt, [.horror], themes: [.supernaturalHorror, .zombies]
        )]
        let related = try TasteTestFixtures.candidate(10, [.horror], themes: [.supernaturalHorror, .zombies])
        let unrelated = try TasteTestFixtures.candidate(11, [.horror], themes: [.slasher])

        #expect(
            try #require(TasteTestFixtures.score(related, with: evidence)).rank
                > #require(TasteTestFixtures.score(unrelated, with: evidence)).rank
        )
    }

    @Test("a perfect average from few votes does not beat a well-known movie")
    func fewVotesAreNotTrusted() throws {
        let unknown = try TasteTestFixtures.candidate(10, [.drama], rating: 10, votes: 5)
        let known = try TasteTestFixtures.candidate(11, [.drama], rating: 8, votes: 5000)

        #expect(TasteScoring.quality(of: known) > TasteScoring.quality(of: unknown))
    }

    @Test("a movie without votes keeps the neutral rating")
    func missingVotes() throws {
        let candidate = try TasteTestFixtures.candidate(10, [.drama], rating: nil, votes: nil)

        #expect(TasteScoring.trustedRating(of: candidate) == 6.3)
    }

    @Test("a badly rated movie is not recommended")
    func badlyRatedMovie() throws {
        let candidate = try TasteTestFixtures.candidate(10, [.drama], rating: 4)

        #expect(TasteTestFixtures.score(candidate, with: []) == nil)
    }

    @Test("ratings matter most while there are few reactions")
    func qualityLeadsForNewViewers() throws {
        let better = try TasteTestFixtures.candidate(10, [.drama], rating: 8)
        let worse = try TasteTestFixtures.candidate(11, [.drama], rating: 7)
        let few = try gap(better, worse, evidence: [])
        let many = try gap(better, worse, evidence: (1 ... 12).map {
            TasteTestFixtures.evidence($0, .loveIt, [.comedy])
        })

        #expect(few > many)
    }

    private func gap(
        _ first: DecisionCandidate,
        _ second: DecisionCandidate,
        evidence: [TasteReactionEvidence]
    ) throws -> Double {
        try #require(TasteTestFixtures.score(first, with: evidence)).rank
            - #require(TasteTestFixtures.score(second, with: evidence)).rank
    }
}
