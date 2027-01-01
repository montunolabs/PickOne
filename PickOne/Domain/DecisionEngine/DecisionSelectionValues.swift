enum DecisionAvailability: Equatable, Sendable {
    case eligible
    case ineligible
    case unknown
}

struct DecisionCandidate: Equatable, Sendable {
    let movieID: Int
    let genres: Set<DecisionGenre>
    /// The genres Movie Detail shows.
    let mainGenres: Set<DecisionGenre>
    let themes: Set<MovieTheme>
    let releaseYear: Int?
    let voteAverage: Double?
    let voteCount: Int?
    let availability: DecisionAvailability

    init?(
        movieID: Int,
        genres: Set<DecisionGenre>,
        mainGenres: Set<DecisionGenre>? = nil,
        themes: Set<MovieTheme> = [],
        releaseYear: Int?,
        voteAverage: Double?,
        voteCount: Int?,
        availability: DecisionAvailability
    ) {
        guard movieID > 0 else {
            return nil
        }

        self.movieID = movieID
        self.genres = genres
        self.mainGenres = mainGenres ?? genres
        self.themes = themes
        self.releaseYear = releaseYear
        self.voteAverage = voteAverage
        self.voteCount = voteCount
        self.availability = availability
    }
}

struct DecisionEngineInput: Equatable, Sendable {
    let profile: TasteProfile
    let candidates: [DecisionCandidate]
    let recommendationExcludedMovieIDs: Set<Int>
    let savedUnwatchedMovieIDs: Set<Int>
    let currentCycleShownMovieIDs: Set<Int>
    var mood: TonightMood?
}

enum DecisionRole: Equatable, Sendable {
    case safeChoice
    case stretchChoice
    case discoveryChoice
}

enum PositiveAnchorReaction: Equatable, Sendable {
    case loved
    case liked
}

enum RecommendationEraMatch: Equatable, Sendable {
    case sameDecade(DecisionDecade)
    case adjacentDecade(candidate: DecisionDecade, anchor: DecisionDecade)
}

struct PositiveAnchorEvidence: Equatable, Sendable {
    let movieID: Int
    let movieTitle: String
    let reaction: PositiveAnchorReaction
    let anchorGenres: [DecisionGenre]?
    let sharedGenres: [DecisionGenre]
    let eraMatch: RecommendationEraMatch?
    var sharedTheme: MovieTheme?
}

struct PositiveAffinityEvidence: Equatable, Sendable {
    let genres: [DecisionGenre]
    let era: DecisionDecade?
    var theme: MovieTheme?
}

enum RecommendationTasteEvidence: Equatable, Sendable {
    case positiveAnchor(PositiveAnchorEvidence)
    case positiveAffinity(PositiveAffinityEvidence)
}

enum RecommendationPrimaryEvidence: Equatable, Sendable {
    case watchlistIntent(match: RecommendationTasteEvidence)
    case positiveAnchor(PositiveAnchorEvidence)
    case positiveGenreAffinity(PositiveAffinityEvidence)
    case sparseQuality
    /// It fits tonight's mood and nothing in the viewer's tastes explains it.
    case tonightMood
}

enum RecommendationDiversityEvidence: Equatable, Sendable {
    case diverseDirection
}

struct RecommendationEvidence: Equatable, Sendable {
    let primary: RecommendationPrimaryEvidence
    let diversity: RecommendationDiversityEvidence?
}

struct DecisionRecommendation: Equatable, Sendable {
    let candidate: DecisionCandidate
    let role: DecisionRole
    let evidence: RecommendationEvidence
}

struct DecisionSelection: Equatable, Sendable {
    let recommendations: [DecisionRecommendation]
}

protocol DecisionSelecting: Sendable {
    func select(from input: DecisionEngineInput) -> DecisionSelection
}
