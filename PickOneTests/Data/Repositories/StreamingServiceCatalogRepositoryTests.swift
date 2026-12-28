import Foundation
@testable import PickOne
import Synchronization
import Testing

@Suite("Streaming service catalog repository")
struct StreamingServiceCatalogRepositoryTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private static let week = DefaultStreamingServiceCatalogRepository.freshnessInterval

    @Test("a recent download is reused and an old one is refreshed")
    func freshness() async throws {
        let remote = RemoteStub(listings: [.netflix])
        let cache = MemoryServiceCache()
        _ = try await repository(remote, cache, at: Self.start).catalog(for: .spain)
        _ = try await repository(remote, cache, at: Self.start + Self.week).catalog(for: .spain)
        #expect(remote.requestedRegions == ["ES"])

        _ = try await repository(remote, cache, at: Self.start + Self.week + 1).catalog(for: .spain)
        #expect(remote.requestedRegions == ["ES", "ES"])
    }

    @Test("each country downloads and keeps its own list")
    func separateCountries() async throws {
        let remote = RemoteStub(listings: [.netflix])
        let cache = MemoryServiceCache()
        let sut = repository(remote, cache, at: Self.start)

        _ = try await sut.catalog(for: .spain)
        let other = try await sut.catalog(for: ViewingRegion(code: "MX"))

        #expect(other.region.code == "MX")
        #expect(remote.requestedRegions == ["ES", "MX"])
        #expect(cache.regions == ["ES", "MX"])
    }

    @Test("without a connection it uses the last download, then the bundled list")
    func offline() async throws {
        let cache = MemoryServiceCache()
        let offline = RemoteStub(listings: nil)
        let bundled = try await repository(offline, cache, at: Self.start).catalog(for: .spain)
        #expect(bundled.services == StreamingService.pilotServices)

        _ = try await repository(RemoteStub(listings: [.netflix]), cache, at: Self.start).catalog(for: .spain)
        let stale = try await repository(offline, cache, at: Self.start + Self.week * 4).catalog(for: .spain)
        #expect(stale.services == [.netflix])
    }

    @Test("an empty response or a damaged file never replaces a usable list")
    func unusableData() async throws {
        let cache = MemoryServiceCache()
        try cache.replace(Data("damaged".utf8), region: .spain)

        let catalog = try await repository(RemoteStub(listings: []), cache, at: Self.start)
            .catalog(for: .spain)

        #expect(catalog.services == StreamingService.pilotServices)
        #expect(try cache.read(region: .spain) == Data("damaged".utf8))
    }

    @Test("a country with no list at all reports it")
    func unavailable() async {
        let sut = repository(RemoteStub(listings: nil), MemoryServiceCache(), at: Self.start)
        await #expect(throws: StreamingServiceCatalogError.unavailable) {
            try await sut.catalog(for: ViewingRegion(code: "MX"))
        }
    }

    @Test("the list still works when it cannot be saved")
    func unwritableCache() async throws {
        let sut = repository(
            RemoteStub(listings: [.netflix]), UnavailableStreamingServiceCacheStore(), at: Self.start
        )
        #expect(try await sut.catalog(for: .spain).services == [.netflix])
    }

    @Test("requests the country's list and reads its own priority")
    func client() async throws {
        let transport = MockHTTPTransport()
        transport.setSuccessResponse(data: Data("""
        {"results":[{"provider_id":9,"provider_name":"Amazon Prime Video","logo_path":"/p.jpg",
        "display_priority":4,"display_priorities":{"ES":7,"US":2}}]}
        """.utf8))
        let sut = TMDBStreamingServiceClient(
            httpClient: URLSessionHTTPClient(
                baseURL: "https://api.themoviedb.org/3",
                session: transport.createMockSession()
            ),
            apiKey: "test-token"
        )

        let listings = try await sut.listings(for: ViewingRegion(code: "US"))

        #expect(listings == [StreamingServiceListing(
            providerID: 9, name: "Amazon Prime Video", logoPath: "/p.jpg", regionalPriority: 2
        )])
        let url = try #require(transport.capturedRequests.first?.url)
        #expect(url.path == "/3/watch/providers/movie")
        #expect(url.query()?.contains("watch_region=US") == true)
    }

    private func repository(
        _ remote: RemoteStub,
        _ cache: any StreamingServiceCacheStore,
        at date: Date
    ) -> DefaultStreamingServiceCatalogRepository {
        DefaultStreamingServiceCatalogRepository(remote: remote, cache: cache, now: { date })
    }
}

private extension StreamingServiceListing {
    static let netflix = StreamingServiceListing(
        providerID: 8, name: "Netflix", logoPath: nil, regionalPriority: 1
    )
}

private final class RemoteStub: StreamingServiceRemoteSource {
    private let result: [StreamingServiceListing]?
    private let requested = Mutex<[String]>([])

    var requestedRegions: [String] {
        requested.withLock { $0 }
    }

    init(listings: [StreamingServiceListing]?) {
        result = listings
    }

    func listings(for region: ViewingRegion) async throws -> [StreamingServiceListing] {
        requested.withLock { $0.append(region.code) }
        guard let result else { throw URLError(.notConnectedToInternet) }
        return result
    }
}

private final class MemoryServiceCache: StreamingServiceCacheStore {
    private let files = Mutex<[String: Data]>([:])

    var regions: [String] {
        files.withLock { $0.keys.sorted() }
    }

    func read(region: ViewingRegion) throws -> Data? {
        files.withLock { $0[region.code] }
    }

    func replace(_ data: Data, region: ViewingRegion) throws {
        files.withLock { $0[region.code] = data }
    }
}
