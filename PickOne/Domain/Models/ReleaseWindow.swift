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
        guard let years else { return nil }
        let calendar = Calendar(identifier: .gregorian)
        guard let earliest = calendar.date(byAdding: .year, value: -years, to: date) else {
            return nil
        }
        let day = calendar.dateComponents([.year, .month, .day], from: earliest)
        guard let year = day.year, let month = day.month, let dayOfMonth = day.day else {
            return nil
        }
        return ReleaseCutoff(year: year, month: month, day: dayOfMonth)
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
}
