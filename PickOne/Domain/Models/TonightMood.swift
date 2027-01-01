import Foundation

/// What the viewer feels like watching tonight. It narrows Home for one night
/// and never changes their saved tastes.
enum TonightMood: String, CaseIterable, Sendable {
    case laugh
    case scare
    case tension
    case action
    case romance
    case newRelease = "new-release"
    case short

    /// A movie needs at least one of these. Empty means any genre.
    var requestedGenreIDs: [Int] {
        switch self {
            case .laugh: [35]
            case .scare: [27]
            case .tension: [53, 80, 9648]
            case .action: [28, 12]
            case .romance: [10749]
            case .newRelease, .short: []
        }
    }

    /// Genres that break the mood: a horror comedy is not for a light evening, and
    /// animated or family horror is made for children.
    var excludedGenreIDs: [Int] {
        switch self {
            case .laugh: [27]
            case .tension: [27, 35]
            case .scare: [16, 10751]
            case .action, .romance, .newRelease, .short: []
        }
    }

    /// The catalog is asked for at least these minutes, which leaves out short films.
    static let minimumRuntime = 60

    /// The accepted minutes, checked in each movie's own data.
    var runtimeRange: ClosedRange<Int>? {
        self == .short ? Self.minimumRuntime ... 99 : nil
    }

    /// Puts the genres asked for first, so a horror movie does not say "Drama".
    func leadingWithRequested(_ genres: [DecisionGenre]) -> [DecisionGenre] {
        genres.filter { requestedGenreIDs.contains($0.id) }
            + genres.filter { !requestedGenreIDs.contains($0.id) }
    }

    func acceptsGenres(_ genreIDs: Set<Int>) -> Bool {
        (requestedGenreIDs.isEmpty || !genreIDs.isDisjoint(with: requestedGenreIDs))
            && genreIDs.isDisjoint(with: excludedGenreIDs)
    }

    func acceptsRuntime(_ minutes: Int?) -> Bool {
        guard let runtimeRange else { return true }
        return minutes.map(runtimeRange.contains) ?? false
    }

    /// The release limits to try in order, from recent to wide. Home moves to the
    /// next one only when fewer than three movies fit. `nil` accepts any date.
    func releaseCutoffs(window: ReleaseWindow, asOf date: Date) -> [ReleaseCutoff?] {
        if self == .newRelease {
            return [6, 12].map { ReleaseCutoff(monthsBefore: date, count: $0) }
        }
        guard let cutoff = window.cutoff(asOf: date) else { return [nil] }
        return [cutoff, nil]
    }
}
