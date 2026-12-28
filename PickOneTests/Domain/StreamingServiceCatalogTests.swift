@testable import PickOne
import Testing

@Suite("Streaming service catalog")
struct StreamingServiceCatalogTests {
    @Test("keeps subscriptions and leaves out stores, free services, channels, and ad plans")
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

        #expect(catalog.services.map(\.name) == ["Netflix", "MUBI"])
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

    @Test("a country without its own order follows the source's priority")
    func otherCountryOrder() throws {
        let catalog = try #require(StreamingServiceCatalogPolicy.catalog(
            from: (1 ... 10).map { listing(1000 + $0, "Service \($0)", 11 - $0) },
            region: ViewingRegion(code: "us")
        ))

        #expect(catalog.region.code == "US")
        #expect(catalog.featured.count == 8)
        #expect(catalog.featured.first?.providerID == 1010)
        #expect(Set(catalog.others.map(\.providerID)) == [1001, 1002])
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
        #expect(DecisionCandidateContext(region: ViewingRegion(code: "US"), selectedProviderIDs: [8]) == nil)
    }

    private func listing(_ id: Int, _ name: String, _ priority: Int) -> StreamingServiceListing {
        StreamingServiceListing(providerID: id, name: name, logoPath: nil, regionalPriority: priority)
    }
}
