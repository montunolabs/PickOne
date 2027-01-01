import Foundation

/// How recent a movie must be for Home to recommend it.
enum ReleaseWindow: String, CaseIterable, Sendable {
    case lastTwoYears = "last-2-years"
    case lastFiveYears = "last-5-years"
    case lastTenYears = "last-10-years"
    case anyTime = "any-time"

    static let standard = ReleaseWindow.lastTwoYears

    private var years: Int? {
        switch self {
            case .lastTwoYears: 2
            case .lastFiveYears: 5
            case .lastTenYears: 10
            case .anyTime: nil
        }
    }

    /// The earliest accepted release day, or `nil` when any date is accepted.
    func cutoff(asOf date: Date) -> ReleaseCutoff? {
        years.flatMap { ReleaseCutoff(monthsBefore: date, count: $0 * 12) }
    }
}

struct ReleaseCutoff: Equatable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    /// Movies carry only a release year outside the catalog query, so the whole
    /// cutoff year is accepted. An unknown year cannot prove a recent release.
    func allows(releaseYear: Int?) -> Bool {
        guard let releaseYear else { return false }
        return releaseYear >= year
    }

    func allows(releaseDate: Date?) -> Bool {
        guard let releaseDate else { return false }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let released = calendar.dateComponents([.year, .month, .day], from: releaseDate)
        guard let releasedYear = released.year, let releasedMonth = released.month,
              let releasedDay = released.day
        else {
            return false
        }
        return (releasedYear, releasedMonth, releasedDay) >= (year, month, day)
    }
}

extension ReleaseCutoff {
    init?(monthsBefore date: Date, count: Int) {
        let calendar = Calendar(identifier: .gregorian)
        guard let earliest = calendar.date(byAdding: .month, value: -count, to: date) else {
            return nil
        }
        let components = calendar.dateComponents([.year, .month, .day], from: earliest)
        guard let year = components.year, let month = components.month, let day = components.day else {
            return nil
        }
        self.init(year: year, month: month, day: day)
    }
}
