import Foundation
@testable import PickOne
import Testing

@Suite("Streaming service catalog")
struct StreamingServiceCatalogTests {
    @Test("keeps subscriptions and free services, and leaves out stores, channels, and ad plans")
    func filtersListings() throws {
        let catalog = try #require(StreamingServiceCatalogPolicy.catalog(
            from: [
                listing(8, "Netflix", 1),
                listing(1796, "Netflix Standard with Ads", 2),
                listing(2, "Apple TV Store", 3),
                listing(541, "rtve", 4),
                listing(201, "MUBI Amazon Channel", 5),
                listing(1854, "AMC Plus Apple TV channel ", 6),
                listing(11, "MUBI", 7),
                listing(11, "MUBI", 8),
                listing(0, "Broken", 9),
                listing(12, "  ", 10),
            ],
            region: .spain
        ))

        #expect(catalog.services.map(\.name) == ["Netflix", "MUBI", "rtve"])
    }

    @Test("Spain shows its best-known services first and the rest by name")
    func spanishOrder() throws {
        let catalog = try #require(StreamingServiceCatalogPolicy.catalog(
            from: [
                listing(393, "FlixOlé", 1),
                listing(1899, "HBO Max", 19),
                listing(283, "Crunchyroll", 5),
                listing(63, "Filmin", 10),
                listing(8, "Netflix", 2),
            ],
            region: .spain
        ))

        #expect(catalog.featured.map(\.providerID) == [8, 1899, 63])
        #expect(catalog.others.map(\.name) == ["Crunchyroll", "FlixOlé"])
        // Existing profiles and Home sets already use these positions.
        #expect(catalog.featured.first == .netflix)
        #expect(catalog.featured.dropFirst().first == .hboMax)
    }

    @Test("a country without its own order shows worldwide services, then the source's priority")
    func otherCountryOrder() throws {
        let catalog = try #require(StreamingServiceCatalogPolicy.catalog(
            from: (1 ... 9).map { listing(1000 + $0, "Service \($0)", 11 - $0) } + [listing(1899, "HBO Max", 40)],
            region: ViewingRegion(code: "mx")
        ))

        #expect(catalog.region.code == "MX")
        #expect(catalog.featured.count == 8)
        #expect(catalog.featured.prefix(2).map(\.providerID) == [1899, 1009])
        #expect(Set(catalog.others.map(\.providerID)) == [1001, 1002])
    }

    @Test("a service that also rents cannot be selected where it does")
    func mixedStores() {
        let listings = [listing(8, "Netflix", 1), listing(35, "Rakuten TV", 2), listing(538, "Plex", 3)]
        func names(_ code: String) -> [String]? {
            StreamingServiceCatalogPolicy.catalog(from: listings, region: ViewingRegion(code: code))?
                .services.map(\.name)
        }

        #expect(names("ES") == ["Netflix", "Plex"])
        #expect(names("US") == ["Netflix"])
    }

    @Test("free services are never among the first ones")
    func freeServicesAreNotFeatured() throws {
        let catalog = try #require(StreamingServiceCatalogPolicy.catalog(
            from: [listing(300, "Pluto TV", 1), listing(1001, "Local", 2), listing(8, "Netflix", 3)],
            region: ViewingRegion(code: "MX")
        ))

        #expect(catalog.featured.map(\.name) == ["Netflix", "Local"])
        #expect(catalog.others.map(\.name) == ["Pluto TV"])
    }

    @Test("a list with nothing selectable is not a catalog")
    func emptyList() {
        #expect(StreamingServiceCatalogPolicy.catalog(from: [], region: .spain) == nil)
        #expect(StreamingServiceCatalogPolicy.catalog(from: [listing(2, "Store", 1)], region: .spain) == nil)
    }

    @Test("a selected service stays listed after the source withdraws it")
    func keepsSelection() throws {
        let retired = StreamingService(providerID: 77, name: "Retired", productOrder: 30)
        let catalog = try #require(StreamingServiceCatalog.bundled(for: .spain))

        let merged = catalog.keeping([.netflix, retired])

        #expect(merged.services == StreamingService.pilotServices + [retired])
    }

    @Test("saved Home sets accept downloaded services but not incomplete ones")
    func decisionEvidence() throws {
        let filmin = try DecisionProviderSnapshot(
            providerID: 63, name: "Filmin", logoPath: nil, productOrder: 6
        )
        #expect(filmin.name == "Filmin")
        #expect(DecisionCandidateContext(region: .spain, selectedProviderIDs: [63]) != nil)
        #expect(DecisionCandidateContext(region: .spain, selectedProviderIDs: [0]) == nil)
        #expect(DecisionCandidateContext(region: ViewingRegion(code: "US"), selectedProviderIDs: [9]) != nil)
        #expect(DecisionCandidateContext(region: ViewingRegion(code: "XX"), selectedProviderIDs: [8]) == nil)
    }

    @Test("the iPhone's country is proposed when it is supported")
    func suggestedCountry() {
        func suggestion(_ identifier: String) -> String {
            ViewingRegion.suggested(for: Locale(identifier: identifier)).code
        }
        #expect(suggestion("es_MX") == "MX")
        #expect(suggestion("en_US") == "US")
        #expect(suggestion("en_FJ") == "ES", "Fiji has no services")
        #expect(suggestion("es") == "ES")
        #expect(ViewingRegion.supported.count == 137)
    }

    @Test("the chosen services stay only in their own country's list")
    func selectionBelongsToItsCountry() async throws {
        let profileRepository = DefaultViewerProfileRepository(store: InMemoryViewerProfileDataStore())
        let retired = StreamingService.hboMax
        _ = try await ViewerProfileTestFixtures.completedProfile(in: profileRepository, services: [retired])
        let sut = GetStreamingServiceCatalog(
            catalogRepository: NetflixOnlyCatalogs(),
            profileRepository: profileRepository
        )

        #expect(try await sut.execute(region: .spain).services == [.netflix, retired])
        #expect(try await sut.execute(region: ViewingRegion(code: "MX")).services == [.netflix])
    }

    private func listing(_ id: Int, _ name: String, _ priority: Int) -> StreamingServiceListing {
        StreamingServiceListing(providerID: id, name: name, logoPath: nil, regionalPriority: priority)
    }
}

private struct NetflixOnlyCatalogs: StreamingServiceCatalogRepository {
    func catalog(for region: ViewingRegion) async throws -> StreamingServiceCatalog {
        StreamingServiceCatalog(region: region, featured: [.netflix], others: [])
    }
}
