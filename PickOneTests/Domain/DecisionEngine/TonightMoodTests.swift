import Foundation
@testable import PickOne
import Testing

@Suite("Tonight mood")
struct TonightMoodTests {
    @Test("Each mood accepts its own genres and rejects the ones that break it", arguments: [
        (mood: TonightMood.laugh, accepted: [35, 18], rejected: [35, 27]),
        (mood: .scare, accepted: [27, 53], rejected: [53]),
        (mood: .scare, accepted: [27, 35], rejected: [27, 16]),
        (mood: .scare, accepted: [27], rejected: [27, 10751]),
        (mood: .tension, accepted: [9648, 18], rejected: [53, 27]),
        (mood: .tension, accepted: [80], rejected: [80, 35]),
        (mood: .action, accepted: [12], rejected: [18]),
        (mood: .romance, accepted: [10749, 35], rejected: [35]),
    ])
    func genres(mood: TonightMood, accepted: [Int], rejected: [Int]) {
        #expect(mood.acceptsGenres(Set(accepted)))
        #expect(!mood.acceptsGenres(Set(rejected)))
    }

    @Test("Recent and short movies can have any genre")
    func moodsWithoutGenres() {
        #expect(TonightMood.newRelease.acceptsGenres([18]))
        #expect(TonightMood.short.acceptsGenres([27]))
    }

    @Test("The genre that was asked for goes first")
    func leadingGenre() {
        let genres = [18, 53, 27].map { DecisionGenre(id: $0, name: nil) }
        #expect(TonightMood.scare.leadingWithRequested(genres).map(\.id) == [27, 18, 53])
        #expect(TonightMood.short.leadingWithRequested(genres) == genres)
    }

    @Test("Short means a known running time under 100 minutes")
    func shortRuntime() {
        #expect(TonightMood.short.acceptsRuntime(99))
        #expect(!TonightMood.short.acceptsRuntime(100))
        #expect(!TonightMood.short.acceptsRuntime(nil))
        #expect(TonightMood.laugh.acceptsRuntime(180))
        #expect(TonightMood.laugh.acceptsRuntime(nil))
    }

    @Test("The mood survives a relaunch that night and is gone the next morning")
    func lastsOneNight() throws {
        let suiteName = "TonightMoodTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        func date(day: Int, hour: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour)))
        }
        func repository() -> UserDefaultsTonightMoodRepository {
            UserDefaultsTonightMoodRepository(suiteName: suiteName, calendar: calendar)
        }

        #expect(try repository().mood(asOf: date(day: 1, hour: 21)) == nil)
        try repository().save(.scare, at: date(day: 1, hour: 21))
        #expect(try repository().mood(asOf: date(day: 1, hour: 23)) == .scare)
        #expect(try repository().mood(asOf: date(day: 2, hour: 2)) == .scare)
        #expect(try repository().mood(asOf: date(day: 2, hour: 5)) == nil)

        try repository().save(.laugh, at: date(day: 2, hour: 1))
        #expect(try repository().mood(asOf: date(day: 2, hour: 4)) == .laugh)
        #expect(try repository().mood(asOf: date(day: 2, hour: 6)) == nil)

        try repository().save(nil, at: date(day: 2, hour: 1))
        #expect(try repository().mood(asOf: date(day: 2, hour: 1)) == nil)
    }

    @Test("A set that reached earlier years is stored as such")
    func storesWiderSearch() async throws {
        for isWider in [true, false] {
            let store = InMemoryDecisionSetDataStore()
            let expected = try await HomeDecisionTestFixtures.snapshot(
                includesEarlierReleases: isWider
            ).decisionSet

            try await DefaultDecisionSetRepository(store: store).replace(expected)

            #expect(await DefaultDecisionSetRepository(store: store).load() == .available(expected))
        }
    }

    @Test("A mood changes the cycle signature; no mood keeps the stored one valid")
    func signature() throws {
        let signer = StableDecisionCycleSigner()
        let profile = CoordinatorTestFixtures.sparseProfile()
        func signature(_ mood: TonightMood?) throws -> DecisionCycleSignature {
            try signer.signature(for: DecisionCycleIdentity(
                engineModelVersion: .current, profile: profile, mood: mood
            ))
        }
        let original = try signer.signature(for: DecisionCycleIdentity(
            engineModelVersion: .current, profile: profile
        ))

        #expect(try signature(nil) == original)
        let moods = try TonightMood.allCases.map { try signature($0) }
        #expect(Set(moods.map(\.rawValue)).count == TonightMood.allCases.count)
        #expect(!moods.contains(original))
    }
}
