@testable import PickOne
import Testing

@Suite("Reasons for a recommendation")
struct TasteDecisionEngineEvidenceTests {
    private let engine = TasteDecisionEngine()

    @Test("a liked movie with the same specific theme explains the match")
    func sharedTheme() throws {
        let evidence = TasteTestFixtures.evidence(
            100, title: "The Housemaid", .loveIt, [.mystery, .thriller], themes: [.psychologicalThriller]
        )
        let anchor = try #require(try anchor(reason(
            for: TasteTestFixtures.candidate(1, [.thriller, .mystery], themes: [.psychologicalThriller]),
            evidence: [evidence]
        )))

        #expect(anchor.movieTitle == "The Housemaid")
        #expect(anchor.reaction == .loved)
        #expect(anchor.sharedTheme == .psychologicalThriller)
        #expect(anchor.sharedGenres.map(\.id) == [53, 9648])
    }

    @Test("a theme that fits many movies is not named")
    func broadTheme() throws {
        let anchor = try #require(try anchor(reason(
            for: TasteTestFixtures.candidate(1, [.drama], themes: [.grief]),
            evidence: [TasteTestFixtures.evidence(100, .likeIt, [.drama], themes: [.grief])]
        )))

        #expect(anchor.sharedTheme == nil)
        #expect(anchor.reaction == .liked)
    }

    @Test(
        "a thriller is not a reason to recommend horror, nor the other way round",
        arguments: [
            (liked: Set([DecisionGenre.thriller]), suggested: Set([DecisionGenre.thriller, .horror])),
            (liked: Set([DecisionGenre.thriller, .horror]), suggested: Set([DecisionGenre.thriller])),
        ]
    )
    func differentAudience(liked: Set<DecisionGenre>, suggested: Set<DecisionGenre>) throws {
        let reason = try reason(
            for: TasteTestFixtures.candidate(1, suggested, themes: [.psychologicalThriller]),
            evidence: [TasteTestFixtures.evidence(100, .loveIt, liked, themes: [.psychologicalThriller])]
        )

        #expect(anchor(reason) == nil)
    }

    @Test("the same genres without a common theme name the genre, not the movie")
    func genresAlone() throws {
        let reason = try reason(
            for: TasteTestFixtures.candidate(1, [.thriller], themes: [.hitmen]),
            evidence: [TasteTestFixtures.evidence(100, .loveIt, [.thriller], themes: [.psychologicalThriller])]
        )

        guard case let .positiveGenreAffinity(affinity) = reason else {
            Issue.record("Expected a genre")
            return
        }
        #expect(affinity.genres == [.thriller])
    }

    @Test("a reason only names a genre shown in Movie Detail")
    func shownGenres() throws {
        let reason = try reason(
            for: TasteTestFixtures.candidate(
                1, [.action, .comedy, .crime, .mystery], mainGenres: [.action, .comedy, .crime]
            ),
            evidence: [TasteTestFixtures.evidence(100, .loveIt, [.mystery, .crime])]
        )

        guard case let .positiveGenreAffinity(affinity) = reason else {
            Issue.record("Expected a genre")
            return
        }
        #expect(affinity.genres == [.crime])
    }

    @Test("a genre the viewer has not liked is never given as their taste")
    func unprovenGenreUsesRatings() throws {
        let reason = try reason(
            for: TasteTestFixtures.candidate(1, [.thriller, .horror]),
            evidence: [TasteTestFixtures.evidence(100, .loveIt, [.thriller])]
        )

        #expect(reason == .sparseQuality)
    }

    @Test("a theme found in two liked movies is a reason without a similar movie")
    func repeatedTheme() throws {
        let reason = try reason(
            for: TasteTestFixtures.candidate(1, [.comedy], themes: [.heists]),
            evidence: [
                TasteTestFixtures.evidence(100, .loveIt, [.crime], themes: [.heists]),
                TasteTestFixtures.evidence(101, .loveIt, [.crime], themes: [.heists]),
            ]
        )

        guard case let .positiveGenreAffinity(affinity) = reason else {
            Issue.record("Expected a theme")
            return
        }
        #expect(affinity.theme == .heists)
        #expect(affinity.genres.isEmpty)
    }

    @Test("genre names come from the rated movies, whatever their order")
    func genreNames() throws {
        let evidence = [
            TasteTestFixtures.evidence(100, title: nil, .loveIt, [DecisionGenre(id: 18, name: "Drama ES")]),
            TasteTestFixtures.evidence(101, title: nil, .loveIt, [.drama]),
        ]
        let candidate = try TasteTestFixtures.candidate(1, [DecisionGenre(id: 18)])
        let forward = try reason(for: candidate, evidence: evidence)

        #expect(try reason(for: candidate, evidence: evidence.reversed()) == forward)
        guard case let .positiveGenreAffinity(affinity) = forward else {
            Issue.record("Expected a genre")
            return
        }
        #expect(affinity.genres.map(\.name) == ["Drama"])
    }

    @Test("a saved movie keeps its reason when there is one")
    func savedMovie() throws {
        let saved = try reason(
            for: TasteTestFixtures.candidate(1, [.drama], themes: [.grief]),
            evidence: [TasteTestFixtures.evidence(100, .loveIt, [.drama], themes: [.grief])],
            isSaved: true
        )
        guard case .watchlistIntent(.positiveAnchor) = saved else {
            Issue.record("Expected the saved movie to keep its match")
            return
        }
        #expect(
            try reason(for: TasteTestFixtures.candidate(1, [.drama]), evidence: [], isSaved: true)
                == .sparseQuality
        )
    }

    @Test("a movie without any honest reason is left out")
    func noReason() throws {
        #expect(try reason(for: TasteTestFixtures.candidate(1, [.drama], rating: 6.4), evidence: []) == nil)
    }

    /// Real TMDB data from the reactions of the Product Owner in December 2026.
    @Test("the reported mismatches do not come back", arguments: [
        ReportedMismatch(movieID: 1, genres: [.horror, .mystery, .crime], themes: [.slasher]),
        ReportedMismatch(movieID: 2, genres: [.music, .drama], themes: [.realLives, .music]),
        ReportedMismatch(movieID: 3, genres: [.horror, .action], themes: [.zombies, .survival]),
        ReportedMismatch(movieID: 4, genres: [.horror, .mystery, .thriller], themes: [.supernaturalHorror]),
        ReportedMismatch(movieID: 5, genres: [.mystery, .thriller, .crime], themes: [.hitmen, .whodunit]),
    ])
    func reportedMismatches(suggestion: ReportedMismatch) throws {
        let evidence = [
            TasteTestFixtures.evidence(
                1_368_166, title: "The Housemaid", .loveIt, [.mystery, .thriller],
                themes: [.psychologicalThriller]
            ),
            TasteTestFixtures.evidence(
                1_330_021, title: "Remarkably Bright Creatures", .likeIt, [.drama, .mystery], themes: [.grief]
            ),
            TasteTestFixtures.evidence(
                1_623_160, title: "In Another's Name", .loveIt, [.mystery, .thriller, .crime],
                themes: [.psychologicalThriller]
            ),
            TasteTestFixtures.evidence(
                969_681, title: "Spider-Man: Brand New Day", .loveIt, [.scienceFiction, .action, .adventure],
                themes: [.superheroes, .bodyHorror]
            ),
        ]

        #expect(try anchor(reason(
            for: TasteTestFixtures.candidate(suggestion.movieID, suggestion.genres, themes: suggestion.themes),
            evidence: evidence
        )) == nil)
    }

    private func reason(
        for candidate: DecisionCandidate,
        evidence: [TasteReactionEvidence],
        isSaved: Bool = false
    ) throws -> RecommendationPrimaryEvidence? {
        engine.select(from: TasteTestFixtures.input(
            evidence,
            candidates: [candidate],
            saved: isSaved ? [candidate.movieID] : []
        )).recommendations.first?.evidence.primary
    }

    private func anchor(_ reason: RecommendationPrimaryEvidence?) -> PositiveAnchorEvidence? {
        guard case let .positiveAnchor(anchor) = reason else { return nil }
        return anchor
    }
}

struct ReportedMismatch: Sendable {
    let movieID: Int
    let genres: Set<DecisionGenre>
    let themes: Set<MovieTheme>
}
