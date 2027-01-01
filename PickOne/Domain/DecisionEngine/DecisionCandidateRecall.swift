import Foundation

struct DecisionCandidateContext: Equatable, Sendable {
    let region: ViewingRegion
    let selectedProviderIDs: [Int]
    let releaseCutoff: ReleaseCutoff?
    let mood: TonightMood?

    init?(
        region: ViewingRegion,
        selectedProviderIDs: [Int],
        releaseCutoff: ReleaseCutoff? = nil,
        mood: TonightMood? = nil
    ) {
        let normalizedProviderIDs = Array(Set(selectedProviderIDs)).sorted()
        guard
            region.isSupported,
            !normalizedProviderIDs.isEmpty,
            normalizedProviderIDs.allSatisfy({ $0 > 0 })
        else {
            return nil
        }

        self.region = region
        self.selectedProviderIDs = normalizedProviderIDs
        self.releaseCutoff = releaseCutoff
        self.mood = mood
    }
}

struct DecisionCandidateSeed: Equatable, Sendable {
    let movieID: Int
    let localizedTitle: String
    let posterPath: String?
    let backdropPath: String?
    let genres: Set<DecisionGenre>
    /// The genres Movie Detail shows.
    let mainGenres: Set<DecisionGenre>
    let releaseYear: Int?
    let releaseDate: Date?
    /// Discover does not return it. Only known for a movie whose detail was read.
    private(set) var runtime: Int?
    let voteAverage: Double?
    let voteCount: Int?

    init?(
        movieID: Int,
        localizedTitle: String,
        posterPath: String?,
        backdropPath: String?,
        genres: Set<DecisionGenre>,
        mainGenres: Set<DecisionGenre>? = nil,
        releaseYear: Int?,
        releaseDate: Date? = nil,
        runtime: Int? = nil,
        voteAverage: Double?,
        voteCount: Int?
    ) {
        let normalizedTitle = localizedTitle.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard movieID > 0, !normalizedTitle.isEmpty else {
            return nil
        }

        self.movieID = movieID
        self.localizedTitle = normalizedTitle
        self.posterPath = Self.normalizedPath(posterPath)
        self.backdropPath = Self.normalizedPath(backdropPath)
        self.genres = genres
        self.mainGenres = mainGenres ?? genres
        self.releaseYear = releaseYear.flatMap { $0 > 0 ? $0 : nil }
        self.releaseDate = releaseDate
        self.runtime = runtime
        self.voteAverage = voteAverage.flatMap {
            $0.isFinite && (0 ... 10).contains($0) ? $0 : nil
        }
        self.voteCount = voteCount.flatMap { $0 >= 0 ? $0 : nil }
    }

    func with(runtime: Int?) -> DecisionCandidateSeed {
        var seed = self
        seed.runtime = runtime
        return seed
    }

    private static func normalizedPath(_ path: String?) -> String? {
        let normalized = path?.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized?.isEmpty == false ? normalized : nil
    }
}

protocol DecisionCandidateRepository: Sendable {
    func discoverPage(
        _ page: Int,
        context: DecisionCandidateContext
    ) async throws -> [DecisionCandidateSeed]

    func discover(
        _ query: DecisionCandidateQuery,
        context: DecisionCandidateContext
    ) async throws -> [DecisionCandidateSeed]
}

struct RecallDecisionCandidates: Sendable {
    private static let candidatesPerPageLimit = 20
    private static let queryRequestLimit = 5
    private let repository: any DecisionCandidateRepository

    init(repository: any DecisionCandidateRepository) {
        self.repository = repository
    }

    func execute(context: DecisionCandidateContext) async throws -> [DecisionCandidateSeed] {
        try await execute(
            pages: RecommendationSearchPolicy.accepted.normalPageRange,
            context: context
        )
    }

    func execute(
        pages: ClosedRange<Int>,
        context: DecisionCandidateContext
    ) async throws -> [DecisionCandidateSeed] {
        try await executeBatch(pages: pages, context: context).candidates
    }

    func executeBatch(
        pages: ClosedRange<Int>,
        context: DecisionCandidateContext
    ) async throws -> RecalledDecisionCandidateBatch {
        var seenMovieIDs = Set<Int>()
        var candidates: [DecisionCandidateSeed] = []
        var requestedPageCount = 0

        for page in pages {
            try Task.checkCancellation()
            RecommendationDiagnosticsContext.operation?.recordDiscoverRequest()
            let pageCandidates = try await repository.discoverPage(
                page,
                context: context
            )
            RecommendationDiagnosticsContext.operation?.recordRecalledCandidates(
                pageCandidates.map(\.movieID)
            )
            requestedPageCount += 1
            try Task.checkCancellation()
            guard !pageCandidates.isEmpty else {
                return RecalledDecisionCandidateBatch(
                    candidates: candidates,
                    requestedPageCount: requestedPageCount,
                    reachedEmptyPage: true
                )
            }

            for candidate in pageCandidates.prefix(Self.candidatesPerPageLimit)
                where seenMovieIDs.insert(candidate.movieID).inserted
            {
                candidates.append(candidate)
            }
        }

        return RecalledDecisionCandidateBatch(
            candidates: candidates,
            requestedPageCount: requestedPageCount,
            reachedEmptyPage: false
        )
    }

    /// These queries only widen the choice, so a failed one is skipped.
    func execute(
        queries: [DecisionCandidateQuery],
        context: DecisionCandidateContext
    ) async throws -> [DecisionCandidateSeed] {
        let results = try await boundedConcurrentMap(
            queries,
            limit: Self.queryRequestLimit
        ) { query -> [DecisionCandidateSeed] in
            RecommendationDiagnosticsContext.operation?.recordDiscoverRequest()
            do {
                let candidates = try await repository.discover(query, context: context)
                RecommendationDiagnosticsContext.operation?.recordRecalledCandidates(
                    candidates.map(\.movieID)
                )
                return Array(candidates.prefix(Self.candidatesPerPageLimit))
            } catch {
                try Task.checkCancellation()
                return []
            }
        }
        return results.flatMap(\.self)
    }
}

struct RecalledDecisionCandidateBatch: Equatable, Sendable {
    private(set) var candidates: [DecisionCandidateSeed]
    private(set) var requestedPageCount: Int
    let reachedEmptyPage: Bool

    mutating func add(_ others: [DecisionCandidateSeed], requestCount: Int) {
        var seenMovieIDs = Set(candidates.map(\.movieID))
        candidates += others.filter { seenMovieIDs.insert($0.movieID).inserted }
        requestedPageCount += requestCount
    }
}
