/// Finds the reason shown on a card. A reason must be something the viewer
/// recognizes: a movie they liked, a theme or genre they like, or good ratings.
struct TasteReasoning: Sendable {
    let model: TasteModel
    let scoring: TasteScoring

    init(model: TasteModel) {
        self.model = model
        scoring = TasteScoring(model: model)
    }

    func primaryEvidence(
        for candidate: DecisionCandidate,
        score: TasteScore,
        isSaved: Bool,
        mood: TonightMood? = nil
    ) -> RecommendationPrimaryEvidence? {
        if let anchor = closestAnchor(for: candidate) {
            return isSaved
                ? .watchlistIntent(match: .positiveAnchor(anchor))
                : .positiveAnchor(anchor)
        }
        if score.unprovenGenreCount == 0, let affinity = strongestAffinity(for: candidate) {
            return isSaved
                ? .watchlistIntent(match: .positiveAffinity(affinity))
                : .positiveGenreAffinity(affinity)
        }
        if score.quality >= 0.55 { return .sparseQuality }
        return mood == nil ? nil : .tonightMood
    }

    private func closestAnchor(for candidate: DecisionCandidate) -> PositiveAnchorEvidence? {
        model.positiveEvidence
            .filter { $0.movieTitle != nil && isComparable(candidate, with: $0) }
            .map { (evidence: $0, similarity: scoring.similarity(of: candidate, to: $0)) }
            .filter { $0.similarity >= 0.28 }
            .max {
                ($0.similarity, $1.evidence.movieID) < ($1.similarity, $0.evidence.movieID)
            }
            .flatMap { anchorEvidence($0.evidence, for: candidate) }
    }

    /// A thriller is not a reason to recommend a horror movie, even when they
    /// share a genre: both must have the same defining genres. Genres alone are not
    /// enough either: a slow mystery and an action movie can have the same ones.
    private func isComparable(
        _ candidate: DecisionCandidate,
        with evidence: TasteReactionEvidence
    ) -> Bool {
        candidate.genres.filter(TasteFeatureWeights.isDefining)
            == evidence.genres.filter(TasteFeatureWeights.isDefining)
            && !candidate.themes.isDisjoint(with: evidence.themes)
            && MovieSimilarity.genres(candidate.genres, evidence.genres) >= 0.3
    }

    private func anchorEvidence(
        _ evidence: TasteReactionEvidence,
        for candidate: DecisionCandidate
    ) -> PositiveAnchorEvidence? {
        let shared = evidence.genres.intersection(candidate.genres).sorted { $0.id < $1.id }
        guard let title = evidence.movieTitle, shared.allSatisfy({ $0.name != nil }) else {
            return nil
        }
        return PositiveAnchorEvidence(
            movieID: evidence.movieID,
            movieTitle: title,
            reaction: evidence.reaction == .loveIt ? .loved : .liked,
            anchorGenres: evidence.genres.sorted { $0.id < $1.id },
            sharedGenres: shared,
            eraMatch: nil,
            sharedTheme: rarestTheme(in: evidence.themes.intersection(candidate.themes), of: candidate)
        )
    }

    private func strongestAffinity(for candidate: DecisionCandidate) -> PositiveAffinityEvidence? {
        let theme = namableThemes(in: candidate.themes, of: candidate)
            .filter { model.likedMovieCount(with: $0) >= 2 }
            .compactMap { theme in strength(of: theme).map { (theme, $0) } }
            .max { ($0.1, $1.0.rawValue) < ($1.1, $0.0.rawValue) }?.0
        if let theme {
            return PositiveAffinityEvidence(genres: [], era: nil, theme: theme)
        }
        let genre = candidate.mainGenres
            .compactMap { genre in strength(of: genre).map { (genre, $0) } }
            .max { ($0.1, $1.0.id) < ($1.1, $0.0.id) }?.0
        return genre.flatMap(readable).map {
            PositiveAffinityEvidence(genres: [$0], era: nil, theme: nil)
        }
    }

    private func rarestTheme(
        in themes: Set<MovieTheme>,
        of candidate: DecisionCandidate
    ) -> MovieTheme? {
        namableThemes(in: themes, of: candidate).max {
            (TasteFeatureWeights.weight(of: $0), $1.rawValue)
                < (TasteFeatureWeights.weight(of: $1), $0.rawValue)
        }
    }

    /// TMDB also tags live-action movies with talking animals as animation.
    private func namableThemes(
        in themes: Set<MovieTheme>,
        of candidate: DecisionCandidate
    ) -> Set<MovieTheme> {
        let isAnimated = candidate.genres.contains(DecisionGenre(id: 16))
        return themes.filter { $0.isSpecific && ($0 != .familyAnimation || isAnimated) }
    }

    private func strength(of theme: MovieTheme) -> Double? {
        guard let affinity = model.affinity(for: theme), affinity > 0.15 else { return nil }
        return affinity * TasteFeatureWeights.weight(of: theme)
    }

    private func strength(of genre: DecisionGenre) -> Double? {
        guard let affinity = model.affinity(for: genre), affinity > 0.15 else { return nil }
        return affinity * TasteFeatureWeights.weight(of: genre)
    }

    /// Discover returns genre IDs only; rated movies carry their names.
    private func readable(_ genre: DecisionGenre) -> DecisionGenre? {
        model.positiveEvidence
            .flatMap(\.genres)
            .filter { $0 == genre }
            .compactMap(\.name)
            .min()
            .map { DecisionGenre(id: genre.id, name: $0) }
    }
}
