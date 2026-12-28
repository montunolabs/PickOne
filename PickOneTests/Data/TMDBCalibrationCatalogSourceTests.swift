import Foundation
@testable import PickOne
import Synchronization
import Testing

@Suite("TMDB calibration catalog source")
struct TMDBCalibrationCatalogSourceTests {
    private static let date = Date(timeIntervalSince1970: 1_798_416_000)

    @Test("the catalog holds one movie per slot in order and can be read back from the cache")
    func buildsCompleteCatalog() async throws {
        let document = try await document(from: StubDiscoveryClient())

        let snapshot = document.snapshot
        #expect(snapshot.movies.map(\.id) == CalibrationSlot.ordered.indices.map { ($0 + 1) * 100 })
        #expect(snapshot.reference.catalogID == "tmdb-calibration")
        #expect(snapshot.updatedAt == Self.date)
        #expect(snapshot.movies[0].titleKnownInSpain == "Título 100")
        #expect(snapshot.movies[0].originalOrEnglishTitle == "Title 100")
        #expect(snapshot.movies[0].year == 1999)
        let cached = try CalibrationCatalogDocumentDecoder().decode(
            document.data,
            expectedRegion: "ES",
            expectedLocale: "es-ES"
        )
        #expect(cached.snapshot == snapshot)
    }

    @Test("movies rated before are not asked again")
    func excludesRatedMovies() async throws {
        let document = try await document(from: StubDiscoveryClient(), rated: [100, 300])

        #expect(document.snapshot.movies[0].id == 101)
        #expect(document.snapshot.movies[2].id == 301)
    }

    @Test("a repeated franchise is replaced, even when the replacement repeats another")
    func replacesRepeatedFranchises() async throws {
        let client = StubDiscoveryClient(franchises: [100: 9, 200: 9, 201: 8, 300: 8])

        let ids = try await document(from: client).snapshot.movies.map(\.id)

        #expect(ids[0] == 100)
        #expect(ids[1] == 201)
        #expect(ids[2] == 301)
        #expect(client.detailRequests.count == Set(client.detailRequests).count)
    }

    @Test("a missing detail year falls back to the discovered one")
    func usesDiscoveredYear() async throws {
        let document = try await document(from: StubDiscoveryClient(detailYear: nil))

        #expect(document.snapshot.movies[0].year == 2001)
    }

    @Test("a failed request makes the source unavailable")
    func requestFailure() async throws {
        for failure in [StubDiscoveryClient.Failure.candidates, .detail] {
            let sut = source(client: StubDiscoveryClient(failure: failure))

            #expect(try await sut.fetch(region: "ES", locale: "es-ES") == .failure(.unavailable))
        }
    }

    @Test("a slot without movies is invalid rather than a shorter catalog")
    func emptySlot() async throws {
        let sut = source(client: StubDiscoveryClient(emptyPosition: 5))

        #expect(try await sut.fetch(region: "ES", locale: "es-ES") == .failure(.invalid))
    }

    @Test("cancellation is not reported as a failure")
    func cancellation() async {
        let sut = source(client: StubDiscoveryClient(failure: .cancellation))

        await #expect(throws: CancellationError.self) {
            try await sut.fetch(region: "ES", locale: "es-ES")
        }
    }

    private func source(
        client: StubDiscoveryClient,
        rated: Set<Int> = []
    ) -> TMDBCalibrationCatalogSource {
        TMDBCalibrationCatalogSource(
            client: client,
            ratedMovieIDs: { rated },
            shuffle: { $0 },
            now: { Self.date }
        )
    }

    private func document(
        from client: StubDiscoveryClient,
        rated: Set<Int> = []
    ) async throws -> CalibrationCatalogDocument {
        let result = try await source(client: client, rated: rated)
            .fetch(region: "ES", locale: "es-ES")
        guard case let .success(document) = result else {
            throw StubDiscoveryClient.UnexpectedResult()
        }
        return document
    }
}

/// The first slot offers movies 100 to 109, the second 200 to 209, and so on.
private final class StubDiscoveryClient: CalibrationDiscoveryClient {
    enum Failure {
        case candidates
        case detail
        case cancellation
    }

    struct UnexpectedResult: Error {}

    private let franchises: [Int: Int]
    private let detailYear: Int?
    private let failure: Failure?
    private let emptyPosition: Int?
    private let requests = Mutex<[Int]>([])
    /// Two slots are equal, so a position is taken once.
    private let takenPositions = Mutex<Set<Int>>([])

    var detailRequests: [Int] {
        requests.withLock { $0 }
    }

    init(
        franchises: [Int: Int] = [:],
        detailYear: Int? = 1999,
        failure: Failure? = nil,
        emptyPosition: Int? = nil
    ) {
        self.franchises = franchises
        self.detailYear = detailYear
        self.failure = failure
        self.emptyPosition = emptyPosition
    }

    func candidates(
        for slot: CalibrationSlot,
        region _: String,
        locale _: String,
        date _: Date
    ) async throws -> [CalibrationCandidate] {
        switch failure {
            case .candidates: throw NetworkError.noData
            case .cancellation: throw CancellationError()
            case .detail, nil: break
        }
        let position = takenPositions.withLock { taken in
            let position = CalibrationSlot.ordered.indices.first {
                CalibrationSlot.ordered[$0] == slot && !taken.contains($0)
            } ?? 0
            taken.insert(position)
            return position
        }
        guard position != emptyPosition else { return [] }
        return (0 ..< 10).map { offset in
            let id = (position + 1) * 100 + offset
            return CalibrationCandidate(
                id: id,
                title: "Título \(id)",
                releaseYear: 2001,
                originalLanguage: slot.language == .any ? "en" : "fr"
            )
        }
    }

    func detail(movieID: Int) async throws -> CalibrationMovieDetail {
        guard failure != .detail else { throw NetworkError.noData }
        requests.withLock { $0.append(movieID) }
        return CalibrationMovieDetail(
            id: movieID,
            englishTitle: "Title \(movieID)",
            releaseYear: detailYear,
            franchiseID: franchises[movieID]
        )
    }
}
