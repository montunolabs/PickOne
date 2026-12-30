@testable import PickOne
import Testing

extension DecisionGenre {
    static let action = DecisionGenre(id: 28, name: "Action")
    static let adventure = DecisionGenre(id: 12, name: "Adventure")
    static let animation = DecisionGenre(id: 16, name: "Animation")
    static let comedy = DecisionGenre(id: 35, name: "Comedy")
    static let crime = DecisionGenre(id: 80, name: "Crime")
    static let drama = DecisionGenre(id: 18, name: "Drama")
    static let family = DecisionGenre(id: 10751, name: "Family")
    static let horror = DecisionGenre(id: 27, name: "Horror")
    static let music = DecisionGenre(id: 10402, name: "Music")
    static let mystery = DecisionGenre(id: 9648, name: "Mystery")
    static let scienceFiction = DecisionGenre(id: 878, name: "Science Fiction")
    static let thriller = DecisionGenre(id: 53, name: "Thriller")
}

enum TasteTestFixtures {
    static func evidence(
        _ movieID: Int,
        title: String? = "Rated movie",
        _ reaction: CalibrationReaction,
        _ genres: Set<DecisionGenre>,
        themes: Set<MovieTheme> = [],
        voteAverage: Double = 7.5
    ) -> TasteReactionEvidence {
        TasteReactionEvidence(
            movieID: movieID,
            movieTitle: title,
            reaction: reaction,
            genres: genres,
            themeKeywords: Set(themes.enumerated().map {
                ThemeKeyword(id: movieID * 100 + $0.offset, theme: $0.element)
            }),
            voteAverage: voteAverage
        )
    }

    static func candidate(
        _ movieID: Int,
        _ genres: Set<DecisionGenre>,
        mainGenres: Set<DecisionGenre>? = nil,
        themes: Set<MovieTheme> = [],
        rating: Double? = 8,
        votes: Int? = 20000,
        availability: DecisionAvailability = .eligible
    ) throws -> DecisionCandidate {
        try #require(DecisionCandidate(
            movieID: movieID,
            genres: genres,
            mainGenres: mainGenres,
            themes: themes,
            releaseYear: 2025,
            voteAverage: rating,
            voteCount: votes,
            availability: availability
        ))
    }

    static func input(
        _ evidence: [TasteReactionEvidence] = [],
        candidates: [DecisionCandidate],
        excluded: Set<Int> = [],
        saved: Set<Int> = [],
        shown: Set<Int> = []
    ) -> DecisionEngineInput {
        DecisionEngineInput(
            profile: TasteProfile(evidence: evidence),
            candidates: candidates,
            recommendationExcludedMovieIDs: excluded,
            savedUnwatchedMovieIDs: saved,
            currentCycleShownMovieIDs: shown
        )
    }

    static func score(
        _ candidate: DecisionCandidate,
        with evidence: [TasteReactionEvidence],
        isSaved: Bool = false
    ) -> TasteScore? {
        TasteScoring(model: TasteModel(profile: TasteProfile(evidence: evidence)))
            .score(candidate, isSaved: isSaved)
    }
}
