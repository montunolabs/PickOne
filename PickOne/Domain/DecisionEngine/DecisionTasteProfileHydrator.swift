import Foundation

enum DecisionTasteProfileHydrationError: Error, Equatable, Sendable {
    case movieUnavailable(movieID: Int)
}

struct HydrateDecisionTasteProfile: Sendable {
    private static let requestLimit = 4

    private let movieRepository: any MovieRepository
    private let themeRepository: any MovieThemeRepository

    init(
        movieRepository: any MovieRepository,
        themeRepository: any MovieThemeRepository
    ) {
        self.movieRepository = movieRepository
        self.themeRepository = themeRepository
    }

    func execute(
        reactions: [Int: MovieReaction]
    ) async throws -> TasteProfile {
        let orderedReactions = reactions.sorted { $0.key < $1.key }
        let results = try await boundedConcurrentMap(
            orderedReactions,
            limit: Self.requestLimit
        ) { movieID, reaction in
            try await hydrate(movieID: movieID, reaction: reaction)
        }

        var orderedEvidence: [TasteReactionEvidence] = []
        orderedEvidence.reserveCapacity(results.count)
        for (index, result) in results.enumerated() {
            guard case let .evidence(evidence) = result else {
                throw DecisionTasteProfileHydrationError.movieUnavailable(
                    movieID: orderedReactions[index].key
                )
            }
            orderedEvidence.append(evidence)
        }
        return TasteProfile(evidence: orderedEvidence)
    }

    private func hydrate(
        movieID: Int,
        reaction: MovieReaction
    ) async throws -> HydrationResult {
        let diagnostics = RecommendationDiagnosticsContext.operation
        diagnostics?.tasteHydrationStarted()
        defer { diagnostics?.tasteHydrationFinished() }
        do {
            async let themeKeywords = themeRepository.themeKeywordsIfAvailable(movieID: movieID)
            let movie = try await movieRepository.getMovieDetail(
                id: movieID,
                policy: .returnCacheElseLoad
            ).value
            guard movie.id == movieID else {
                return .failure
            }
            return await .evidence(TasteReactionEvidence(
                movieID: movieID,
                movieTitle: movie.title,
                reaction: reaction.calibrationReaction,
                genres: Set(movie.genres.map {
                    DecisionGenre(id: $0.id, name: $0.name)
                }),
                themeKeywords: themeKeywords,
                voteAverage: movie.voteCount > 0 ? movie.rating : nil
            ))
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return .failure
        }
    }
}

private enum HydrationResult: Sendable {
    case evidence(TasteReactionEvidence)
    case failure
}

extension MovieReaction {
    var calibrationReaction: CalibrationReaction {
        switch self {
            case .loveIt: .loveIt
            case .likeIt: .likeIt
            case .itWasOkay: .itWasOkay
            case .didNotLikeIt: .didNotLikeIt
        }
    }
}
