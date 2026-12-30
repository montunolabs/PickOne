@testable import PickOne
import Testing

@Suite("Selection of the three movies")
struct TasteDecisionEngineSelectionTests {
    private let engine = TasteDecisionEngine()

    private let horrorFan = [
        TasteTestFixtures.evidence(100, .loveIt, [.horror], themes: [.supernaturalHorror]),
        TasteTestFixtures.evidence(101, .loveIt, [.horror, .thriller], themes: [.supernaturalHorror]),
        TasteTestFixtures.evidence(102, .likeIt, [.horror, .mystery]),
        TasteTestFixtures.evidence(103, .likeIt, [.thriller]),
    ]

    @Test("the safe choice stays in the genre the viewer prefers")
    func safeChoiceFollowsFocus() throws {
        let selection = try engine.select(from: TasteTestFixtures.input(horrorFan, candidates: [
            TasteTestFixtures.candidate(1, [.thriller], rating: 8.8),
            TasteTestFixtures.candidate(2, [.horror], themes: [.supernaturalHorror], rating: 7),
        ]))

        #expect(selection.recommendations.first?.candidate.movieID == 2)
        #expect(selection.recommendations.map(\.role) == [.safeChoice, .stretchChoice])
    }

    @Test("the second movie is unlike the first")
    func stretchChoiceIsDifferent() throws {
        let selection = try engine.select(from: TasteTestFixtures.input(horrorFan, candidates: [
            TasteTestFixtures.candidate(1, [.horror], themes: [.supernaturalHorror], rating: 8),
            TasteTestFixtures.candidate(2, [.horror], themes: [.supernaturalHorror], rating: 7.9),
            TasteTestFixtures.candidate(3, [.thriller, .crime], rating: 7),
        ]))
        let stretch = try #require(selection.recommendations.dropFirst().first)

        #expect(stretch.candidate.movieID == 3)
        #expect(stretch.evidence.diversity == .diverseDirection)
    }

    @Test("the discovery is a well-rated movie few people know")
    func discoveryChoiceIsLessKnown() throws {
        let selection = try engine.select(from: TasteTestFixtures.input(horrorFan, candidates: [
            TasteTestFixtures.candidate(1, [.horror], themes: [.supernaturalHorror], rating: 8.2),
            TasteTestFixtures.candidate(2, [.thriller, .crime], rating: 8),
            TasteTestFixtures.candidate(3, [.thriller, .drama], rating: 8.1),
            TasteTestFixtures.candidate(4, [.thriller, .drama], rating: 7.6, votes: 600),
        ]))

        #expect(selection.recommendations.last?.candidate.movieID == 4)
        #expect(selection.recommendations.last?.role == .discoveryChoice)
    }

    @Test("only movies on the viewer's services are considered")
    func availability() throws {
        let selection = try engine.select(from: TasteTestFixtures.input(candidates: [
            TasteTestFixtures.candidate(1, [.drama], availability: .ineligible),
            TasteTestFixtures.candidate(2, [.drama], availability: .unknown),
            TasteTestFixtures.candidate(3, [.drama]),
        ]))

        #expect(selection.recommendations.map(\.candidate.movieID) == [3])
    }

    @Test("rated, excluded, and already shown movies are left out")
    func exclusions() throws {
        let selection = try engine.select(from: TasteTestFixtures.input(
            [TasteTestFixtures.evidence(1, .itWasOkay, [.drama])],
            candidates: (1 ... 4).map { try TasteTestFixtures.candidate($0, [.drama]) },
            excluded: [2],
            shown: [3]
        ))

        #expect(selection.recommendations.map(\.candidate.movieID) == [4])
    }

    @Test("a set is smaller rather than filled with a bad movie")
    func noBackfill() throws {
        let selection = try engine.select(from: TasteTestFixtures.input(candidates: [
            TasteTestFixtures.candidate(1, [.drama], rating: 8.5),
            TasteTestFixtures.candidate(2, [.drama], rating: 5),
        ]))

        #expect(selection.recommendations.map(\.candidate.movieID) == [1])
    }

    @Test("a saved movie wins a close decision")
    func savedMovieAdvantage() throws {
        let candidates = try [
            TasteTestFixtures.candidate(1, [.drama], rating: 7.52),
            TasteTestFixtures.candidate(2, [.drama], rating: 7.5),
        ]
        let selection = engine.select(from: TasteTestFixtures.input(candidates: candidates, saved: [2]))

        #expect(selection.recommendations.first?.candidate.movieID == 2)
    }

    @Test("equal movies are ordered by their TMDB ID")
    func tieBreak() throws {
        let selection = try engine.select(from: TasteTestFixtures.input(candidates: [
            TasteTestFixtures.candidate(20, [.drama]),
            TasteTestFixtures.candidate(10, [.drama]),
        ]))

        #expect(selection.recommendations.map(\.candidate.movieID) == [10, 20])
    }

    @Test("choosing again among the winners keeps their roles")
    func selectionIsStable() throws {
        let ranked = try engine.rankedCandidates(from: TasteTestFixtures.input(horrorFan, candidates: [
            TasteTestFixtures.candidate(1, [.horror], themes: [.supernaturalHorror], rating: 8.2),
            TasteTestFixtures.candidate(2, [.thriller, .crime], rating: 8),
            TasteTestFixtures.candidate(3, [.thriller, .drama], rating: 7.6, votes: 600),
            TasteTestFixtures.candidate(4, [.drama], rating: 7.4),
        ]))
        let selection = engine.select(from: ranked)
        let winners = Set(selection.recommendations.map(\.candidate.movieID))

        #expect(engine.select(from: ranked.filter { winners.contains($0.candidate.movieID) }) == selection)
    }

    @Test("a movie needs a valid TMDB ID")
    func invalidIdentity() {
        #expect(DecisionCandidate(
            movieID: 0,
            genres: [.drama],
            releaseYear: 2020,
            voteAverage: 8,
            voteCount: 1000,
            availability: .eligible
        ) == nil)
    }
}
