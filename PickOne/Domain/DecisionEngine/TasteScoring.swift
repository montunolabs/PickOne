import Foundation

struct TasteScore: Equatable, Sendable {
    let rank: Double
    let quality: Double
    /// Similarity to the closest liked movie, from 0 to 1.
    let similarity: Double
    let focus: Double
    /// Defining genres, such as horror, that the viewer has not liked yet.
    let unprovenGenreCount: Int
    /// Close to something the viewer liked, in the genres they prefer.
    let isSafe: Bool
}

struct TasteScoring: Sendable {
    let model: TasteModel
    /// Asking for a genre tonight overrides what the viewer's ratings say of it.
    var requestedGenreIDs: Set<Int> = []

    /// Returns `nil` when the movie should never be recommended: people rate it
    /// badly, or it belongs to a genre the viewer has rejected. A saved movie is
    /// exempt, because the viewer asked for it.
    func score(_ candidate: DecisionCandidate, isSaved: Bool) -> TasteScore? {
        let quality = Self.quality(of: candidate)
        let definingGenres = candidate.genres.filter {
            TasteFeatureWeights.isDefining($0) && !requestedGenreIDs.contains($0.id)
        }
        guard isSaved || (quality > 0 && !definingGenres.contains(where: isRejected)) else {
            return nil
        }

        let unprovenCount = definingGenres.count { (model.affinity(for: $0) ?? 0) <= 0 }
        let liked = model.positiveEvidence.map { similarity(of: candidate, to: $0) }
        let disliked = model.negativeEvidence.map { similarity(of: candidate, to: $0) }
        let closestLiked = liked.max() ?? 0
        let focus = candidate.genres.map(model.focus).max() ?? 0

        let personal = 0.30 * (genreAffinity(of: candidate) + 0.3) / 0.9
            + 0.15 * (themeAffinity(of: candidate) + 0.2) / 0.8
            + 0.35 * min(1, Self.combined(liked) / 0.6)
        let confidence = model.confidence
        let qualityWeight = 0.20 + 0.50 * (1 - confidence)
        let rank = 100 * (confidence * personal + qualityWeight * quality)
            + 14 * focus
            - 8 * Double(unprovenCount)
            - 10 * max(0, (disliked.max() ?? 0) - closestLiked)
            + (isSaved ? 2 : 0)

        return TasteScore(
            rank: rank,
            quality: quality,
            similarity: closestLiked,
            focus: focus,
            unprovenGenreCount: unprovenCount,
            isSafe: unprovenCount == 0
                && focus >= model.strongestFocus * 0.75
                && closestLiked >= 0.25
                && Self.trustedRating(of: candidate) >= 6.4
        )
    }

    /// The TMDB average pulled towards 6.3 while a movie has few votes, so a
    /// movie with ten perfect votes does not beat a well-known one.
    static func trustedRating(of candidate: DecisionCandidate) -> Double {
        let votes = Double(max(0, candidate.voteCount ?? 0))
        let average = candidate.voteAverage ?? 0
        return (votes * average + 150 * 6.3) / (votes + 150)
    }

    static func quality(of candidate: DecisionCandidate) -> Double {
        min(1, max(0, (trustedRating(of: candidate) - 5.5) / 2.5))
    }

    /// Similarity to one rated movie. Liked counts a little less than loved.
    func similarity(of candidate: DecisionCandidate, to evidence: TasteReactionEvidence) -> Double {
        let content = MovieSimilarity.content(
            genres: candidate.genres,
            themes: candidate.themes,
            otherGenres: evidence.genres,
            otherThemes: evidence.themes
        )
        return evidence.reaction == .likeIt ? content * 0.85 : content
    }

    private func isRejected(_ genre: DecisionGenre) -> Bool {
        guard let affinity = model.affinity(for: genre) else { return false }
        return affinity < TasteModel.singleDislikeFloor - 1e-9
    }

    private func genreAffinity(of candidate: DecisionCandidate) -> Double {
        let genres = candidate.genres.sorted { $0.id < $1.id }
        let total = genres.map(TasteFeatureWeights.weight(of:)).reduce(0, +)
        guard total > 0 else { return 0 }
        return genres
            .map { TasteFeatureWeights.weight(of: $0) * (model.affinity(for: $0) ?? 0) }
            .reduce(0, +) / total
    }

    private func themeAffinity(of candidate: DecisionCandidate) -> Double {
        let themes = candidate.themes.sorted { $0.rawValue < $1.rawValue }
        let total = themes.map(TasteFeatureWeights.weight(of:)).reduce(0, +)
        // A single matching theme is weak evidence.
        return themes
            .map { TasteFeatureWeights.weight(of: $0) * (model.affinity(for: $0) ?? 0) }
            .reduce(0, +) / max(total, 2.5)
    }

    /// Mostly the closest liked movie, plus some credit for resembling three.
    private static func combined(_ similarities: [Double]) -> Double {
        let best = similarities.sorted(by: >).prefix(3)
        guard let closest = best.first else { return 0 }
        return closest * 0.7 + best.reduce(0, +) / Double(best.count) * 0.3
    }
}
