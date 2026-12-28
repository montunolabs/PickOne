import Foundation
@testable import PickOne
import Testing

@MainActor
struct HomeDecisionPlacementTests {
    @Test("retained movies keep their place when a replacement changes their role")
    func retainedMoviesKeepTheirPlace() async throws {
        func snapshot(_ movies: [(Int, DecisionRole)]) throws -> ThreeForTonightSnapshot {
            try HomeDecisionTestFixtures.snapshot(
                recommendations: movies.map { try HomeDecisionTestFixtures.recommendation(movieID: $0.0, role: $0.1) },
                setID: UUID()
            )
        }
        let useCase = try HomeDecisionUseCase(results: [
            .success(.usable(snapshot([(101, .safeChoice), (202, .stretchChoice), (303, .discoveryChoice)]))),
            .success(.usable(snapshot([(101, .safeChoice), (303, .stretchChoice), (404, .discoveryChoice)]))),
            .success(.usable(snapshot([(404, .safeChoice), (101, .stretchChoice), (505, .discoveryChoice)]))),
        ])
        let sut = HomeDecisionViewModel(threeForTonight: useCase)
        sut.load()
        await waitForItems([101, 202, 303], in: sut)

        try sut.reconcile(after: #require(DecisionViewerStateChange(
            movieID: 202, impact: .eligibilityChanged, snapshotID: ViewerStateSnapshotID(rawValue: UUID())
        )))
        await waitForItems([101, 404, 303], in: sut)
        guard case let .loaded(replaced, _, _) = sut.state else {
            Issue.record("Expected a replacement set")
            return
        }
        #expect(replaced.items.map(\.id) == [101, 404, 303])
        #expect(replaced.items.map(\.decisionRole) == [.safeChoice, .discoveryChoice, .stretchChoice])

        sut.refresh()
        await waitForItems([404, 101, 505], in: sut)
        guard case let .loaded(refreshed, _, _) = sut.state else {
            Issue.record("Expected a refreshed set")
            return
        }
        #expect(refreshed.items.map(\.id) == [404, 101, 505], "An explicit refresh starts in role order")
    }

    private func waitForItems(
        _ expectedIDs: [Int],
        in sut: HomeDecisionViewModel
    ) async {
        for _ in 0 ..< 100 {
            if case let .loaded(set, _, _) = sut.state,
               set.items.map(\.id) == expectedIDs
            {
                return
            }
            await Task.yield()
        }
    }
}
