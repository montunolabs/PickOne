import Foundation

enum CalibrationCatalogRemoteResult: Equatable, Sendable {
    case success(CalibrationCatalogDocument)
    case failure(CalibrationCatalogRemoteFailure)
}

protocol CalibrationCatalogRemoteSource: Sendable {
    func fetch(
        region: String,
        locale: String
    ) async throws -> CalibrationCatalogRemoteResult
}

struct UnavailableCatalogRemoteSource: CalibrationCatalogRemoteSource {
    func fetch(
        region _: String,
        locale _: String
    ) async throws -> CalibrationCatalogRemoteResult {
        .failure(.unavailable)
    }
}

/// Builds a calibration catalog from the movies TMDB users know best.
struct TMDBCalibrationCatalogSource: CalibrationCatalogRemoteSource {
    static let catalogID = "tmdb-calibration"
    /// Raise it when the slots or selection rules change.
    static let rulesVersion = 2
    /// A new pick can reveal another shared franchise. Four rounds covered
    /// every case in a 1,000-run simulation with live data.
    private static let maximumFranchiseRounds = 6

    private let client: any CalibrationDiscoveryClient
    private let ratedMovieIDs: @Sendable () async -> Set<Int>
    private let shuffle: @Sendable ([Int]) -> [Int]
    private let now: @Sendable () -> Date
    private let decoder = CalibrationCatalogDocumentDecoder()

    init(
        client: any CalibrationDiscoveryClient,
        ratedMovieIDs: @escaping @Sendable () async -> Set<Int>,
        shuffle: @escaping @Sendable ([Int]) -> [Int] = { $0.shuffled() },
        now: @escaping @Sendable () -> Date = Date.init
    ) {
        self.client = client
        self.ratedMovieIDs = ratedMovieIDs
        self.shuffle = shuffle
        self.now = now
    }

    func fetch(
        region: String,
        locale: String
    ) async throws -> CalibrationCatalogRemoteResult {
        let date = now()
        do {
            async let rated = ratedMovieIDs()
            let candidates = try await candidates(region: region, locale: locale, date: date)
            let selection = await CalibrationSelection(
                candidates: candidates.map { $0.map(\.id) },
                ratedMovieIDs: rated,
                shuffle: shuffle
            )
            guard let details = try await resolveDetails(for: selection) else {
                return .failure(.invalid)
            }
            let document = CalibrationCatalogDocumentDTO(
                schemaVersion: CalibrationCatalogValidator.supportedSchemaVersion,
                catalogID: Self.catalogID,
                version: Self.rulesVersion,
                region: region,
                locale: locale,
                updatedAt: ISO8601DateFormatter().string(from: date),
                movies: movies(details: details, candidates: candidates)
            )
            return try .success(
                decoder.decode(
                    JSONEncoder().encode(document),
                    expectedRegion: region,
                    expectedLocale: locale
                )
            )
        } catch is CalibrationCatalogDocumentError {
            return .failure(.invalid)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return .failure(.unavailable)
        }
    }

    private func candidates(
        region: String,
        locale: String,
        date: Date
    ) async throws -> [[CalibrationCandidate]] {
        try await concurrentMap(CalibrationSlot.ordered) { slot in
            try await client.candidates(for: slot, region: region, locale: locale, date: date)
        }
    }

    /// Only a movie's detail names its franchise, so details are requested for
    /// the selected movies, and again for the ones that replace a repeat.
    private func resolveDetails(
        for selection: CalibrationSelection
    ) async throws -> [CalibrationMovieDetail]? {
        var known: [Int: CalibrationMovieDetail] = [:]
        for _ in 0 ..< Self.maximumFranchiseRounds {
            guard let movieIDs = selection.movieIDs(
                franchises: known.compactMapValues(\.franchiseID)
            ) else {
                return nil
            }
            let missing = movieIDs.filter { known[$0] == nil }
            guard !missing.isEmpty else {
                return movieIDs.compactMap { known[$0] }
            }
            let details = try await concurrentMap(missing) { try await client.detail(movieID: $0) }
            for (movieID, detail) in zip(missing, details) {
                known[movieID] = detail
            }
        }
        return nil
    }

    private func movies(
        details: [CalibrationMovieDetail],
        candidates: [[CalibrationCandidate]]
    ) -> [CalibrationCatalogMovieDTO] {
        zip(details, candidates).enumerated().compactMap { position, element in
            let (detail, slotCandidates) = element
            guard let candidate = slotCandidates.first(where: { $0.id == detail.id }) else {
                return nil
            }
            return CalibrationCatalogMovieDTO(
                order: position,
                block: CalibrationSlot.block(at: position).rawValue,
                tmdbMovieID: candidate.id,
                titleKnownInSpain: candidate.title,
                originalOrEnglishTitle: detail.englishTitle,
                year: detail.releaseYear ?? candidate.releaseYear,
                originalLanguage: candidate.originalLanguage
            )
        }
    }

    private func concurrentMap<Element: Sendable, Output: Sendable>(
        _ elements: [Element],
        _ transform: @escaping @Sendable (Element) async throws -> Output
    ) async throws -> [Output] {
        try await withThrowingTaskGroup(of: (Int, Output).self) { group in
            for (index, element) in elements.enumerated() {
                group.addTask { try await (index, transform(element)) }
            }
            var outputs: [(Int, Output)] = []
            for try await output in group {
                outputs.append(output)
            }
            return outputs.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }
}
