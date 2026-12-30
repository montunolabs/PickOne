import Foundation

/// What the viewer's reactions say about genres and themes.
struct TasteModel: Sendable {
    let positiveEvidence: [TasteReactionEvidence]
    let negativeEvidence: [TasteReactionEvidence]
    private let genreAffinities: [DecisionGenre: Double]
    private let themeAffinities: [MovieTheme: Double]
    private let genreFocus: [DecisionGenre: Double]
    private let likedThemeCounts: [MovieTheme: Int]

    init(profile: TasteProfile) {
        let evidence = profile.evidence.filter(\.reaction.isTasteEvidence)
        positiveEvidence = evidence.filter(\.reaction.isPositive)
        negativeEvidence = evidence.filter { $0.reaction == .didNotLikeIt }
        genreAffinities = Self.affinities(of: evidence, features: \.genres)
        themeAffinities = Self.affinities(of: evidence, features: \.themes)
        genreFocus = Self.focus(positiveEvidence)
        likedThemeCounts = positiveEvidence.flatMap(\.themes).reduce(into: [:]) {
            $0[$1, default: 0] += 1
        }
    }

    /// From -0.7 to 1, or `nil` when no rated movie has the genre.
    func affinity(for genre: DecisionGenre) -> Double? {
        genreAffinities[genre]
    }

    func affinity(for theme: MovieTheme) -> Double? {
        themeAffinities[theme]
    }

    /// How much more often the viewer likes a genre than its share of movies
    /// would explain. From 0 to 1.
    func focus(on genre: DecisionGenre) -> Double {
        genreFocus[genre] ?? 0
    }

    func likedMovieCount(with theme: MovieTheme) -> Int {
        likedThemeCounts[theme] ?? 0
    }

    var strongestFocus: Double {
        genreFocus.values.max() ?? 0
    }

    /// Trust in the profile, from 0 to 1.
    var confidence: Double {
        let count = Double(positiveEvidence.count + negativeEvidence.count)
        return count / (count + 3)
    }

    /// Genres with a clear positive signal, strongest first.
    var preferredGenres: [DecisionGenre] {
        genreAffinities
            .filter { $0.value > 0.1 }
            .map { (genre: $0.key, strength: $0.value * TasteFeatureWeights.weight(of: $0.key)) }
            .sorted { ($1.strength, $0.genre.id) < ($0.strength, $1.genre.id) }
            .map(\.genre)
    }

    private static func affinities<Feature: Hashable>(
        of evidence: [TasteReactionEvidence],
        features: (TasteReactionEvidence) -> Set<Feature>
    ) -> [Feature: Double] {
        var reactions: [Feature: [Double]] = [:]
        for item in evidence.sorted(by: { $0.movieID < $1.movieID }) {
            for feature in features(item) {
                reactions[feature, default: []].append(value(of: item))
            }
        }
        return reactions.mapValues(affinity)
    }

    /// Liking something says more than disliking it: a horror fan also finds bad
    /// horror movies. One liked movie keeps the signal positive, and a single
    /// dislike is never enough to reject a genre.
    private static func affinity(_ values: [Double]) -> Double {
        let liked = values.filter { $0 > 0 }
        let disliked = values.filter { $0 < 0 }
        let dislikeWeight = liked.isEmpty ? 1.0 : 0.5
        let total = liked.reduce(0, +) + disliked.reduce(0, +) * dislikeWeight
        let affinity = total / (Double(values.count) + 1.5)
        if !liked.isEmpty {
            return max(affinity, 0.05)
        }
        return disliked.count < 2 ? max(affinity, singleDislikeFloor) : affinity
    }

    static let singleDislikeFloor = -0.12

    private static func value(of evidence: TasteReactionEvidence) -> Double {
        switch evidence.reaction {
            case .loveIt:
                1
            case .likeIt:
                0.6
            case .didNotLikeIt:
                // Disliking a movie that everyone finds bad says little about
                // its genre.
                -0.7 * min(1, max(0.25, ((evidence.voteAverage ?? 6.3) - 5) / 2.5))
            case .itWasOkay, .haveNotSeenIt, .doNotKnowIt:
                0
        }
    }

    private static func focus(_ liked: [TasteReactionEvidence]) -> [DecisionGenre: Double] {
        guard liked.count >= 3 else { return [:] }
        return liked.flatMap(\.genres)
            .reduce(into: [DecisionGenre: Int]()) { $0[$1, default: 0] += 1 }
            .filter { $0.value >= 2 }
            .reduce(into: [:]) { focus, count in
                let share = Double(count.value) / Double(liked.count)
                let excess = (share - TasteFeatureWeights.share(of: count.key)) / 0.5
                focus[count.key] = max(0, min(1, excess))
            }
    }
}
