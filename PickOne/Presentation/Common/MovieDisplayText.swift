import Foundation

enum MovieDisplayText {
    /// Joins the facts that exist: "2025 · 8.1".
    static func facts(_ values: String?...) -> String? {
        let present = values.compactMap(\.self).filter { !$0.isEmpty }
        return present.isEmpty ? nil : present.joined(separator: " · ")
    }

    /// TMDB lists the most relevant genres first; more than three would wrap.
    static func genres(_ names: [String]) -> String? {
        names.isEmpty ? nil : names.prefix(DecisionGenre.mainCount).joined(separator: " · ")
    }

    /// `nil` when nobody has rated the movie.
    static func rating(_ value: Double, locale: Locale = .current) -> String? {
        guard value > 0 else { return nil }
        return value.formatted(.number.precision(.fractionLength(1)).locale(locale))
    }

    /// "2 h 6 min". `nil` when TMDB does not know it, which it sends as zero.
    static func runtime(_ minutes: Int?, locale: Locale = .current) -> String? {
        guard let minutes, minutes > 0 else { return nil }
        let formatter = DateComponentsFormatter()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        formatter.calendar = calendar
        formatter.unitsStyle = .abbreviated
        formatter.allowedUnits = [.hour, .minute]
        formatter.maximumUnitCount = 2
        return formatter.string(from: TimeInterval(minutes * 60))
    }

    /// TMDB writes its notes about a role in English in every language.
    static func character(_ name: String, bundle: Bundle = .main) -> String {
        [
            ("(singing voice)", String(localized: "(singing voice)", bundle: bundle)),
            ("(voice)", String(localized: "(voice)", bundle: bundle)),
            ("(uncredited)", String(localized: "(uncredited)", bundle: bundle)),
        ].reduce(name) { text, note in
            text.replacingOccurrences(of: note.0, with: note.1, options: .caseInsensitive)
        }
    }

    static func added(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        switch day(of: date, now: now, calendar: calendar) {
            case .today: String(localized: "Added today")
            case .yesterday: String(localized: "Added yesterday")
            case let .other(text): String(localized: "Added on \(text)")
        }
    }

    static func picked(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        switch day(of: date, now: now, calendar: calendar) {
            case .today: String(localized: "You picked it today")
            case .yesterday: String(localized: "You picked it yesterday")
            case let .other(text): String(localized: "You picked it on \(text)")
        }
    }

    private enum Day {
        case today
        case yesterday
        case other(String)
    }

    private static func day(of date: Date, now: Date, calendar: Calendar) -> Day {
        if calendar.isDate(date, inSameDayAs: now) { return .today }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday)
        {
            return .yesterday
        }
        let style = Date.FormatStyle(calendar: calendar, timeZone: calendar.timeZone).day().month(.abbreviated)
        let sameYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
        return .other(date.formatted(sameYear ? style : style.year()))
    }
}
