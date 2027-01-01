/// Discover queries beyond overall popularity.
enum DecisionCandidateQuery: Hashable, Sendable {
    case popular(genreID: Int)
    case topRated(genreID: Int)
    /// The best of what the context asks for, when its mood already sets the genre.
    case bestRated
    case themed(keywordIDs: [Int], page: Int)
}

/// Looks for movies the viewer may like that are not popular enough to appear in
/// the first Discover pages.
enum TasteRecallPlan {
    private static let genreLimit = 4
    private static let keywordLimit = 20
    private static let themedPages = 1 ... 2

    static func queries(for profile: TasteProfile, mood: TonightMood? = nil) -> [DecisionCandidateQuery] {
        let model = TasteModel(profile: profile)
        let moodSetsGenre = mood?.requestedGenreIDs.isEmpty == false
        let genres = moodSetsGenre ? [.bestRated] : model.preferredGenres.prefix(genreLimit).flatMap { genre in
            [
                DecisionCandidateQuery.popular(genreID: genre.id),
                .topRated(genreID: genre.id),
            ]
        }
        let keywordIDs = keywordIDs(in: model.positiveEvidence)
        guard !keywordIDs.isEmpty else { return genres }
        return genres + themedPages.map { .themed(keywordIDs: keywordIDs, page: $0) }
    }

    private static func keywordIDs(in evidence: [TasteReactionEvidence]) -> [Int] {
        var weights: [Int: Double] = [:]
        for keyword in evidence.flatMap(\.themeKeywords) {
            weights[keyword.id, default: 0] += TasteFeatureWeights.weight(of: keyword.theme)
        }
        return weights
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }
            .prefix(keywordLimit)
            .map(\.key)
    }
}
