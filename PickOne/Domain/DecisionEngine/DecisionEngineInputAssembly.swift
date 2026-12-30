import Foundation

enum DecisionEngineInputAssemblyError: Error, Equatable, Sendable {
    case invalidCandidateContext
    case candidateRecallFailed
    case tasteHydrationFailed(movieID: Int)
    case availabilitySourceUnavailable
}

struct DecisionInputCandidate: Equatable, Sendable {
    let seed: DecisionCandidateSeed
    let availabilityOutcome: AvailabilityOutcome
    let decisionCandidate: DecisionCandidate

    var availability: DecisionAvailability {
        decisionCandidate.availability
    }
}

struct DecisionEngineInputSnapshot: Equatable, Sendable {
    let trustedState: TrustedDecisionState
    let candidates: [DecisionInputCandidate]
    let input: DecisionEngineInput
}

struct PreparedDecisionEngineInput: Equatable, Sendable {
    let trustedState: TrustedDecisionState
    let profile: P1TasteProfile
    let candidateContext: DecisionCandidateContext
    let availabilityContext: AvailabilityViewingContext
}

struct DecisionInputCandidateBatch: Equatable, Sendable {
    let candidates: [DecisionInputCandidate]
    let recalledMovieIDs: Set<Int>
    let requestedPageCount: Int
    let recalledCandidateCount: Int
    let reachedEmptyPage: Bool
    let maximumSimultaneousAvailabilityChecks: Int
    let hasUnresolvedAvailability: Bool

    func adding(_ watchlist: WatchlistCandidateBatch) -> Self {
        Self(
            candidates: candidates + watchlist.candidates,
            recalledMovieIDs: recalledMovieIDs.union(watchlist.recalledMovieIDs),
            requestedPageCount: requestedPageCount,
            recalledCandidateCount: recalledCandidateCount
                + watchlist.recalledMovieIDs.count,
            reachedEmptyPage: reachedEmptyPage,
            maximumSimultaneousAvailabilityChecks: max(
                maximumSimultaneousAvailabilityChecks,
                watchlist.maximumSimultaneousAvailabilityChecks
            ),
            hasUnresolvedAvailability: hasUnresolvedAvailability
                || watchlist.hasUnresolvedCandidates
        )
    }
}

struct WatchlistCandidateBatch: Equatable, Sendable {
    let candidates: [DecisionInputCandidate]
    let recalledMovieIDs: Set<Int>
    let maximumSimultaneousAvailabilityChecks: Int
    let hasUnresolvedCandidates: Bool
}

struct AssembleDecisionEngineInput: Sendable {
    private static let availabilityRequestLimit = 8

    private let recallCandidates: RecallDecisionCandidates
    private let tasteProfileHydrator: HydrateDecisionTasteProfile
    private let movieRepository: any MovieRepository
    private let availabilityRepository: any AvailabilityRepository
    private let availabilityEvaluator: DecisionAvailabilityEvaluator
    private let contentLocale: MovieContentLocale

    init(
        candidateRepository: any DecisionCandidateRepository,
        movieRepository: any MovieRepository,
        availabilityRepository: any AvailabilityRepository,
        availabilityEvaluator: DecisionAvailabilityEvaluator = DecisionAvailabilityEvaluator(),
        contentLocale: MovieContentLocale = MovieContentLocale(effectiveLocale: .current)
    ) {
        recallCandidates = RecallDecisionCandidates(repository: candidateRepository)
        tasteProfileHydrator = HydrateDecisionTasteProfile(
            movieRepository: movieRepository
        )
        self.movieRepository = movieRepository
        self.availabilityRepository = availabilityRepository
        self.availabilityEvaluator = availabilityEvaluator
        self.contentLocale = contentLocale
    }

    func execute(
        trustedState: TrustedDecisionState,
        currentCycleShownMovieIDs: Set<Int>
    ) async throws -> DecisionEngineInputSnapshot {
        let prepared = try await prepare(trustedState: trustedState)
        let batch = try await recallAndEnrich(
            pages: RecommendationSearchPolicy.accepted.normalPageRange,
            prepared: prepared,
            excludingMovieIDs: trustedState.recommendationExcludedMovieIDs
                .union(currentCycleShownMovieIDs),
            alreadyRecalledMovieIDs: []
        )
        return snapshot(
            prepared: prepared,
            candidates: batch.candidates,
            currentCycleShownMovieIDs: currentCycleShownMovieIDs
        )
    }

    func prepare(
        trustedState: TrustedDecisionState
    ) async throws -> PreparedDecisionEngineInput {
        let context = try candidateContext(for: trustedState)
        let tasteProfile: P1TasteProfile
        do {
            tasteProfile = try await tasteProfileHydrator.execute(
                reactions: trustedState.reactions
            )
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as DecisionTasteProfileHydrationError {
            switch error {
                case let .movieUnavailable(movieID):
                    throw DecisionEngineInputAssemblyError.tasteHydrationFailed(
                        movieID: movieID
                    )
            }
        }
        return PreparedDecisionEngineInput(
            trustedState: trustedState,
            profile: tasteProfile,
            candidateContext: context,
            availabilityContext: AvailabilityViewingContext(
                region: trustedState.profile.region,
                selectedServices: trustedState.profile.selectedServices
            )
        )
    }

    func recallAndEnrich(
        pages: ClosedRange<Int>,
        prepared: PreparedDecisionEngineInput,
        excludingMovieIDs: Set<Int>,
        alreadyRecalledMovieIDs: Set<Int>
    ) async throws -> DecisionInputCandidateBatch {
        let recalled: RecalledDecisionCandidateBatch
        do {
            recalled = try await recallCandidates.executeBatch(
                pages: pages,
                context: prepared.candidateContext
            )
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw DecisionEngineInputAssemblyError.candidateRecallFailed
        }

        let eligibleSeeds = recalled.candidates.filter {
            !excludingMovieIDs.contains($0.movieID)
                && !alreadyRecalledMovieIDs.contains($0.movieID)
        }
        let enrichment = try await enrichAvailability(
            eligibleSeeds,
            context: prepared.availabilityContext
        )
        return DecisionInputCandidateBatch(
            candidates: enrichment.candidates,
            recalledMovieIDs: Set(recalled.candidates.map(\.movieID)),
            requestedPageCount: recalled.requestedPageCount,
            recalledCandidateCount: recalled.candidates.count,
            reachedEmptyPage: recalled.reachedEmptyPage,
            maximumSimultaneousAvailabilityChecks: min(
                Self.availabilityRequestLimit,
                eligibleSeeds.count
            ),
            hasUnresolvedAvailability: enrichment.hasUnresolvedAvailability
        )
    }

    /// Recalls saved movies that Discover did not return, so a Watchlist title
    /// always competes regardless of its TMDB popularity.
    func recallWatchlist(
        prepared: PreparedDecisionEngineInput,
        excludingMovieIDs: Set<Int>
    ) async throws -> WatchlistCandidateBatch {
        let movieIDs = prepared.trustedState.savedUnwatchedMovieIDs
            .subtracting(excludingMovieIDs)
            .sorted()
        RecommendationDiagnosticsContext.operation?.recordRecalledCandidates(movieIDs)
        let results = try await boundedResults(for: movieIDs) { movieID in
            try await watchlistRecall(
                movieID: movieID,
                context: prepared.availabilityContext
            )
        }
        return WatchlistCandidateBatch(
            candidates: results.compactMap(\.candidate),
            recalledMovieIDs: Set(movieIDs),
            maximumSimultaneousAvailabilityChecks: min(
                Self.availabilityRequestLimit,
                movieIDs.count
            ),
            hasUnresolvedCandidates: results.contains(where: \.isUnresolved)
        )
    }

    func snapshot(
        prepared: PreparedDecisionEngineInput,
        candidates: [DecisionInputCandidate],
        currentCycleShownMovieIDs: Set<Int>
    ) -> DecisionEngineInputSnapshot {
        let candidates = candidates.filter {
            prepared.trustedState.acceptsRelease(
                ofMovieID: $0.seed.movieID,
                releaseYear: $0.seed.releaseYear
            )
        }
        let input = DecisionEngineInput(
            profile: prepared.profile,
            candidates: candidates.map(\.decisionCandidate),
            recommendationExcludedMovieIDs: prepared.trustedState
                .recommendationExcludedMovieIDs,
            savedUnwatchedMovieIDs: prepared.trustedState.savedUnwatchedMovieIDs,
            currentCycleShownMovieIDs: currentCycleShownMovieIDs
        )
        return DecisionEngineInputSnapshot(
            trustedState: prepared.trustedState,
            candidates: candidates,
            input: input
        )
    }

    private func candidateContext(
        for trustedState: TrustedDecisionState
    ) throws -> DecisionCandidateContext {
        guard let context = DecisionCandidateContext(
            region: trustedState.profile.region,
            selectedProviderIDs: trustedState.profile.selectedServices.map(\.providerID),
            releaseCutoff: trustedState.releaseCutoff
        ) else {
            throw DecisionEngineInputAssemblyError.invalidCandidateContext
        }
        return context
    }

    private func enrichAvailability(
        _ seeds: [DecisionCandidateSeed],
        context: AvailabilityViewingContext
    ) async throws -> AvailabilityEnrichmentBatch {
        let completed = try await boundedResults(for: seeds) { seed in
            let enrichment = try await availabilityOutcome(
                for: seed.movieID,
                context: context
            )
            return try AvailabilityEnrichment(
                candidate: makeInputCandidate(
                    seed: seed,
                    outcome: enrichment.outcome
                ),
                requestFailed: enrichment.requestFailed
            )
        }
        return AvailabilityEnrichmentBatch(
            candidates: completed.map(\.candidate),
            hasUnresolvedAvailability: completed.contains(where: \.requestFailed)
        )
    }

    /// Verifies availability before metadata, so saved movies outside the
    /// selected services cost a single request.
    private func watchlistRecall(
        movieID: Int,
        context: AvailabilityViewingContext
    ) async throws -> WatchlistRecall {
        let availability = try await availabilityOutcome(for: movieID, context: context)
        guard case .eligible = availability.outcome else {
            return WatchlistRecall(
                candidate: nil,
                isUnresolved: availability.requestFailed
            )
        }
        let movie: Movie
        do {
            // Discover seeds use the app language; match them.
            movie = try await movieRepository.getMovieDetail(
                id: movieID,
                contentLocale: contentLocale,
                policy: .returnCacheElseLoad
            ).value
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return WatchlistRecall(candidate: nil, isUnresolved: true)
        }
        guard movie.id == movieID, let seed = DecisionCandidateSeed(movie: movie) else {
            return WatchlistRecall(candidate: nil, isUnresolved: true)
        }
        return try WatchlistRecall(
            candidate: makeInputCandidate(seed: seed, outcome: availability.outcome),
            isUnresolved: false
        )
    }

    /// Runs `operation` for every element with at most
    /// `availabilityRequestLimit` in flight, preserving the input order.
    private func boundedResults<Element: Sendable, Output: Sendable>(
        for elements: [Element],
        operation: @escaping @Sendable (Element) async throws -> Output
    ) async throws -> [Output] {
        var results = [Output?](repeating: nil, count: elements.count)
        var nextIndex = 0

        try await withThrowingTaskGroup(of: (Int, Output).self) { group in
            func addTask(at index: Int) {
                let element = elements[index]
                group.addTask {
                    try await (index, operation(element))
                }
            }

            while nextIndex < min(Self.availabilityRequestLimit, elements.count) {
                addTask(at: nextIndex)
                nextIndex += 1
            }

            while let (index, output) = try await group.next() {
                results[index] = output
                try Task.checkCancellation()
                if nextIndex < elements.count {
                    addTask(at: nextIndex)
                    nextIndex += 1
                }
            }
        }
        return results.compactMap { $0 }
    }

    private func availabilityOutcome(
        for movieID: Int,
        context: AvailabilityViewingContext
    ) async throws -> AvailabilityResolution {
        AvailabilityDiagnosticsContext.operation?.recordCheck()
        do {
            guard let evidence = try await availabilityRepository.getVerifiedEvidence(
                movieID: movieID,
                region: context.region,
                policy: .useFreshCache
            ) else {
                return AvailabilityResolution(
                    outcome: .unknown(reason: .regionalEvidenceMissing),
                    requestFailed: false
                )
            }
            guard evidence.regionalEvidence.movieID == movieID else {
                return AvailabilityResolution(
                    outcome: .unknown(reason: .regionalEvidenceMissing),
                    requestFailed: true
                )
            }
            let outcome = availabilityEvaluator.evaluate(evidence, context: context)
            return AvailabilityResolution(
                outcome: outcome,
                requestFailed: outcome.isUnresolvedVerification
            )
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return AvailabilityResolution(
                outcome: .unknown(reason: .verificationFailed),
                requestFailed: true
            )
        }
    }

    private func makeInputCandidate(
        seed: DecisionCandidateSeed,
        outcome: AvailabilityOutcome
    ) throws -> DecisionInputCandidate {
        let availability: DecisionAvailability = switch outcome {
            case .eligible: .eligible
            case .ineligible: .ineligible
            case .unknown: .unknown
        }
        guard let candidate = DecisionCandidate(
            movieID: seed.movieID,
            genres: seed.genres,
            releaseYear: seed.releaseYear,
            voteAverage: seed.voteAverage,
            voteCount: seed.voteCount,
            availability: availability
        ) else {
            throw DecisionEngineInputAssemblyError.candidateRecallFailed
        }
        return DecisionInputCandidate(
            seed: seed,
            availabilityOutcome: outcome,
            decisionCandidate: candidate
        )
    }
}

private struct AvailabilityResolution: Sendable {
    let outcome: AvailabilityOutcome
    let requestFailed: Bool
}

private struct WatchlistRecall: Sendable {
    let candidate: DecisionInputCandidate?
    let isUnresolved: Bool
}

private extension DecisionCandidateSeed {
    init?(movie: Movie) {
        self.init(
            movieID: movie.id,
            localizedTitle: movie.title,
            posterPath: movie.posterPath,
            backdropPath: movie.backdropPath,
            genres: Set(movie.genres.map { DecisionGenre(id: $0.id) }),
            releaseYear: movie.releaseYear,
            voteAverage: movie.rating,
            voteCount: movie.voteCount
        )
    }
}

private struct AvailabilityEnrichment: Sendable {
    let candidate: DecisionInputCandidate
    let requestFailed: Bool
}

private struct AvailabilityEnrichmentBatch: Sendable {
    let candidates: [DecisionInputCandidate]
    let hasUnresolvedAvailability: Bool
}

private extension AvailabilityOutcome {
    var isUnresolvedVerification: Bool {
        if case .unknown = self { return true }
        return false
    }
}
