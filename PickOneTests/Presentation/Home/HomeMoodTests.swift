import Foundation
@testable import PickOne
import Synchronization
import Testing

@MainActor
@Suite("Mood chosen in Home")
struct HomeMoodTests {
    @Test("Choosing a mood saves it, covers the cards, and asks for a new set")
    func choosing() async throws {
        let repository = InMemoryTonightMoodRepository()
        let useCase = try HomeDecisionUseCase(results: [result(101), result(202), result(303)])
        let sut = HomeDecisionViewModel(threeForTonight: useCase, moodRepository: repository)
        sut.load()
        try await wait { movieIDs(sut) == [101] && !sut.isFindingMore }

        sut.select(.scare)
        #expect(sut.mood == .scare)
        #expect(repository.mood(asOf: .now) == .scare)
        #expect(sut.isFindingMore)
        try await wait { movieIDs(sut) == [202] }
        #expect(sut.replacementMovieIDs.isEmpty, "A set the viewer asked for is not marked")

        sut.select(nil)
        #expect(sut.mood == nil)
        #expect(repository.mood(asOf: .now) == nil)
        try await wait { movieIDs(sut) == [303] }
    }

    @Test("Choosing the current mood again does nothing")
    func choosingTheSame() {
        let sut = HomeDecisionViewModel(
            threeForTonight: HomeDecisionUseCase(results: []),
            moodRepository: InMemoryTonightMoodRepository(.laugh)
        )

        sut.select(.laugh)

        #expect(sut.mood == .laugh)
        #expect(!sut.isFindingMore)
    }

    @Test("When the night is over, Home goes back to anything")
    func expires() async throws {
        let repository = InMemoryTonightMoodRepository(.laugh)
        let useCase = try HomeDecisionUseCase(results: [result(101), result(202)])
        let sut = HomeDecisionViewModel(threeForTonight: useCase, moodRepository: repository)
        sut.homeDidAppear()
        sut.load()
        try await wait { movieIDs(sut) == [101] && !sut.isFindingMore }
        #expect(sut.mood == .laugh)

        repository.save(nil, at: .now)
        sut.appDidBecomeActive()

        #expect(sut.mood == nil)
        try await wait { movieIDs(sut) == [202] }
    }

    @Test("Home explains older movies, naming the service when there is only one")
    func notice() async throws {
        let recent = try result(101)
        let widened = try result(202, includesEarlierReleases: true)
        let sut = HomeDecisionViewModel(
            threeForTonight: HomeDecisionUseCase(results: [recent, widened]),
            moodRepository: InMemoryTonightMoodRepository(.laugh)
        )
        sut.load()
        try await wait { movieIDs(sut) == [101] && !sut.isFindingMore }
        #expect(notice(sut) == nil)

        sut.refresh()
        try await wait { movieIDs(sut) == [202] }
        #expect(try #require(notice(sut)).contains("Netflix"))
    }

    private func result(
        _ movieID: Int,
        includesEarlierReleases: Bool = false
    ) throws -> Result<ThreeForTonightResult, Error> {
        try .success(.usable(HomeDecisionTestFixtures.snapshot(
            recommendations: [HomeDecisionTestFixtures.recommendation(movieID: movieID)],
            setID: UUID(),
            includesEarlierReleases: includesEarlierReleases
        )))
    }

    private func movieIDs(_ sut: HomeDecisionViewModel) -> [Int] {
        guard case let .loaded(set, _, _) = sut.state else { return [] }
        return set.items.map(\.id)
    }

    private func notice(_ sut: HomeDecisionViewModel) -> String? {
        guard case let .loaded(set, _, _) = sut.state else { return nil }
        return set.notice
    }

    private func wait(until condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(2))
        }
        #expect(condition())
    }
}

private final class InMemoryTonightMoodRepository: TonightMoodRepository {
    private let value: Mutex<TonightMood?>

    init(_ mood: TonightMood? = nil) {
        value = Mutex(mood)
    }

    func mood(asOf _: Date) -> TonightMood? {
        value.withLock { $0 }
    }

    func save(_ mood: TonightMood?, at _: Date) {
        value.withLock { $0 = mood }
    }
}
