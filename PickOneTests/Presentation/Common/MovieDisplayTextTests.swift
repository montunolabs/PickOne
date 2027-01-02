import Foundation
@testable import PickOne
import Testing

struct MovieDisplayTextTests {
    @Test func factsSkipMissingValues() {
        #expect(MovieDisplayText.facts("2025", nil, "8.1") == "2025 · 8.1")
        #expect(MovieDisplayText.facts(nil, "") == nil)
    }

    @Test func ratingFollowsTheLocaleAndHidesUnratedMovies() {
        #expect(MovieDisplayText.rating(7.74, locale: Locale(identifier: "en_US")) == "7.7")
        #expect(MovieDisplayText.rating(7.74, locale: Locale(identifier: "es_ES")) == "7,7")
        #expect(MovieDisplayText.rating(0) == nil)
    }

    @Test func runtimeFollowsTheLocaleAndHidesUnknownValues() {
        let spanish = Locale(identifier: "es_ES")
        #expect(MovieDisplayText.runtime(126, locale: spanish) == "2 h 6 min")
        #expect(MovieDisplayText.runtime(45, locale: spanish) == "45 min")
        #expect(MovieDisplayText.runtime(126, locale: Locale(identifier: "en_US"))?.contains("2h") == true)
        #expect(MovieDisplayText.runtime(0, locale: spanish) == nil)
        #expect(MovieDisplayText.runtime(nil, locale: spanish) == nil)
    }

    @Test(
        "TMDB's notes about a role are in the app language, and the role is not changed",
        arguments: [
            ("Maui (voice)", "Maui (voz)"),
            ("Duke / Guard (Voice)", "Duke / Guard (voz)"),
            ("Darth Vader (voice) (uncredited)", "Darth Vader (voz) (sin acreditar)"),
            ("Young Hercules (singing voice)", "Young Hercules (voz cantada)"),
            ("Red Six (Porkins)", "Red Six (Porkins)"),
            ("The voice", "The voice"),
        ]
    )
    func characterNotes(original: String, expected: String) throws {
        let url = try #require(Bundle.main.url(forResource: "es", withExtension: "lproj"))
        let spanish = try #require(Bundle(url: url))
        #expect(MovieDisplayText.character(original, bundle: spanish) == expected)
    }

    @Test func recentDatesUseWords() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 1)))
        let today = now.addingTimeInterval(-1800)
        let yesterday = now.addingTimeInterval(-2 * 3600)
        let older = now.addingTimeInterval(-5 * 24 * 3600)

        #expect(MovieDisplayText.added(today, now: now, calendar: calendar) == String(localized: "Added today"))
        #expect(
            MovieDisplayText.added(yesterday, now: now, calendar: calendar) == String(localized: "Added yesterday")
        )
        #expect(MovieDisplayText.added(older, now: now, calendar: calendar).contains("5"))
    }
}
