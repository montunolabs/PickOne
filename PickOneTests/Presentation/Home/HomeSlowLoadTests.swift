import Foundation
@testable import PickOne
import Testing

@MainActor
struct HomeSlowLoadTests {
    @Test("a load that replaces the set covers the old movies until the new ones arrive")
    func slowLoadShowsProgress() async throws {
        let useCase = try SlowSecondLoadUseCase(
            first: .usable(HomeDecisionTestFixtures.snapshot()),
            second: .usable(HomeDecisionTestFixtures.snapshot(recommendations: [
                HomeDecisionTestFixtures.recommendation(movieID: 202, role: .safeChoice),
            ], setID: UUID()))
        )
        let sut = HomeDecisionViewModel(threeForTonight: useCase, slowLoadSleep: { _ in await Task.yield() })
        sut.load()
        try await wait { movieIDs(sut) == [101] && !sut.isFindingMore }

        sut.load()
        try await wait { sut.isFindingMore }
        #expect(movieIDs(sut) == [101])
        #expect(isRefreshing(sut))

        await useCase.gate.open()
        try await wait { movieIDs(sut) == [202] }
        #expect(!sut.isFindingMore)
        #expect(!isRefreshing(sut))
    }

    @Test("a load that is not slow never covers the movies")
    func fastLoadShowsNoProgress() async throws {
        let useCase = try SlowSecondLoadUseCase(
            first: .usable(HomeDecisionTestFixtures.snapshot()),
            second: .usable(HomeDecisionTestFixtures.snapshot())
        )
        await useCase.gate.open()
        let sut = HomeDecisionViewModel(
            threeForTonight: useCase,
            slowLoadSleep: { _ in try await Task.sleep(for: .seconds(60)) }
        )
        sut.load()
        try await wait { movieIDs(sut) == [101] }

        sut.load()
        #expect(!sut.isFindingMore)
        #expect(!isRefreshing(sut))
    }

    private func movieIDs(_ sut: HomeDecisionViewModel) -> [Int] {
        guard case let .loaded(set, _, _) = sut.state else { return [] }
        return set.items.map(\.id)
    }

    private func isRefreshing(_ sut: HomeDecisionViewModel) -> Bool {
        guard case let .loaded(_, isRefreshing, _) = sut.state else { return false }
        return isRefreshing
    }

    private func wait(until condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(2))
        }
        #expect(condition())
    }
}

private actor SlowSecondLoadUseCase: ThreeForTonightUseCase {
    let gate = HomeDecisionOperationGate()
    private let first: ThreeForTonightResult
    private let second: ThreeForTonightResult
    private var loadCount = 0

    init(first: ThreeForTonightResult, second: ThreeForTonightResult) {
        self.first = first
        self.second = second
    }

    func load() async throws -> ThreeForTonightResult {
        loadCount += 1
        guard loadCount > 1 else { return first }
        await gate.wait()
        return second
    }

    func refresh() async throws -> ThreeForTonightResult {
        first
    }

    func repairAfterEligibilityChange(_: DecisionEligibilityChange) async throws -> ThreeForTonightResult {
        first
    }

    func reconcileAfterViewerStateChange(_: DecisionViewerStateChange) async throws -> ThreeForTonightResult {
        first
    }
}
