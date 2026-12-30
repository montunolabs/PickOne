@testable import PickOne
import Testing

@Suite("Discover queries from taste")
struct TasteRecallPlanTests {
    @Test("a viewer without reactions adds no queries")
    func emptyProfile() {
        #expect(TasteRecallPlan.queries(for: TasteProfile(evidence: [])).isEmpty)
    }

    @Test("queries cover the preferred genres and the themes of liked movies")
    func likedGenresAndThemes() {
        let queries = TasteRecallPlan.queries(for: TasteProfile(evidence: [
            TasteTestFixtures.evidence(1, .loveIt, [.horror], themes: [.zombies]),
            TasteTestFixtures.evidence(2, .didNotLikeIt, [.comedy], themes: [.heists]),
        ]))

        #expect(queries == [
            .popular(genreID: 27),
            .topRated(genreID: 27),
            .themed(keywordIDs: [100], page: 1),
            .themed(keywordIDs: [100], page: 2),
        ])
    }

    @Test("queries are bounded")
    func bounds() {
        let queries = TasteRecallPlan.queries(for: TasteProfile(evidence: [
            TasteTestFixtures.evidence(
                1,
                .loveIt,
                [.horror, .drama, .comedy, .crime, .action, .mystery],
                themes: Set(MovieTheme.allCases)
            ),
        ]))

        #expect(queries.count == 10)
        guard case let .themed(keywordIDs, _) = queries.last else {
            Issue.record("Expected a themed query")
            return
        }
        #expect(keywordIDs.count == 20)
    }
}
