/// Compares what two movies are about. Every shared feature counts by how rare
/// it is, so sharing "Drama" says less than sharing "Horror".
enum MovieSimilarity {
    static func genres(_ first: Set<DecisionGenre>, _ second: Set<DecisionGenre>) -> Double {
        weightedJaccard(first, second, weight: TasteFeatureWeights.weight(of:))
    }

    /// Half genres and half themes.
    static func content(
        genres first: Set<DecisionGenre>,
        themes firstThemes: Set<MovieTheme>,
        otherGenres second: Set<DecisionGenre>,
        otherThemes secondThemes: Set<MovieTheme>
    ) -> Double {
        0.5 * genres(first, second) + 0.5 * themes(firstThemes, secondThemes)
    }

    /// How alike two cards of the same Decision Set look to the viewer.
    static func overlap(_ first: DecisionCandidate, _ second: DecisionCandidate) -> Double {
        0.6 * genres(first.genres, second.genres)
            + 0.4 * weightedJaccard(
                first.themes,
                second.themes,
                weight: TasteFeatureWeights.weight(of:)
            )
    }

    /// TMDB describes popular movies with many more keywords. `coverage` keeps a
    /// movie with few keywords comparable with one that has many.
    private static func themes(_ first: Set<MovieTheme>, _ second: Set<MovieTheme>) -> Double {
        let shared = first.intersection(second)
        let smallest = min(total(first), total(second))
        let coverage = smallest > 0 ? min(1, total(shared) / smallest) : 0
        let certainty = min(1, Double(shared.count) / 2)
        return 0.5 * weightedJaccard(first, second, weight: TasteFeatureWeights.weight(of:))
            + 0.5 * coverage * certainty
    }

    private static func total(_ themes: Set<MovieTheme>) -> Double {
        sum(themes, weight: TasteFeatureWeights.weight(of:))
    }

    private static func weightedJaccard<Feature: Hashable>(
        _ first: Set<Feature>,
        _ second: Set<Feature>,
        weight: (Feature) -> Double
    ) -> Double {
        let union = sum(first.union(second), weight: weight)
        guard union > 0 else { return 0 }
        return sum(first.intersection(second), weight: weight) / union
    }

    /// Adds in a fixed order. Sets have none, and floating-point sums depend on
    /// it, which would make the same input rank differently between launches.
    private static func sum<Feature>(
        _ features: Set<Feature>,
        weight: (Feature) -> Double
    ) -> Double {
        features.map(weight).sorted().reduce(0, +)
    }
}
