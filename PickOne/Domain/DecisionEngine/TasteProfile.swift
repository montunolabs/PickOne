import Foundation

struct DecisionGenre: Hashable, Sendable {
    /// Movie Detail shows this many genres, and a reason only names one of them.
    /// TMDB lists the most relevant ones first.
    static let mainCount = 3

    let id: Int
    let name: String?

    init(id: Int, name: String? = nil) {
        self.id = id
        self.name = name?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }

    static func == (lhs: DecisionGenre, rhs: DecisionGenre) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

/// Only stored recommendations from the first engine model name an era.
struct DecisionDecade: Hashable, Sendable {
    let startingYear: Int

    init(year: Int) {
        startingYear = year - year % 10
    }

    init?(releaseYear: Int?) {
        guard let releaseYear, releaseYear > 0 else {
            return nil
        }
        self.init(year: releaseYear)
    }
}

struct TasteReactionEvidence: Equatable, Sendable {
    let movieID: Int
    let movieTitle: String?
    let reaction: CalibrationReaction
    let genres: Set<DecisionGenre>
    let themeKeywords: Set<ThemeKeyword>
    let voteAverage: Double?

    init(
        movieID: Int,
        movieTitle: String? = nil,
        reaction: CalibrationReaction,
        genres: Set<DecisionGenre>,
        themeKeywords: Set<ThemeKeyword> = [],
        voteAverage: Double? = nil
    ) {
        self.movieID = movieID
        self.movieTitle = movieTitle?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        self.reaction = reaction
        self.genres = genres
        self.themeKeywords = themeKeywords
        self.voteAverage = voteAverage
    }

    var themes: Set<MovieTheme> {
        Set(themeKeywords.map(\.theme))
    }
}

struct TasteProfile: Equatable, Sendable {
    let evidence: [TasteReactionEvidence]
}

extension CalibrationReaction {
    var isPositive: Bool {
        switch self {
            case .loveIt, .likeIt: true
            case .itWasOkay, .didNotLikeIt, .haveNotSeenIt, .doNotKnowIt: false
        }
    }

    var isTasteEvidence: Bool {
        switch self {
            case .loveIt, .likeIt, .itWasOkay, .didNotLikeIt: true
            case .haveNotSeenIt, .doNotKnowIt: false
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
