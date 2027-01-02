import Foundation
@testable import PickOne
import Testing

@Suite("Country of the App Store account")
struct StoreCountryTests {
    @Test("the store's three-letter code becomes a supported country", arguments: [
        ("ESP", "ES"), ("USA", "US"), ("GBR", "GB"), ("MEX", "MX"), ("ROU", "RO"), ("XKS", "XK"),
        ("FJI", nil), ("ZZZ", nil), ("", nil), (nil, nil),
    ] as [(String?, String?)])
    func region(storeCode: String?, expected: String?) async {
        let sut = AppStoreCountryRepository(countryCode: { storeCode })

        #expect(await sut.region()?.code == expected)
    }

    @Test("a store that does not answer does not hold onboarding back")
    func timeout() async {
        let sut = AppStoreCountryRepository(
            countryCode: {
                try? await Task.sleep(for: .seconds(30))
                return "ESP"
            },
            timeout: .milliseconds(20)
        )
        let start = ContinuousClock.now

        #expect(await sut.region() == nil)
        #expect(ContinuousClock.now - start < .seconds(10))
    }

    @Test("onboarding proposes the store's country before the iPhone's region")
    func proposal() async throws {
        #expect(try await proposedRegion(store: .spain).code == "ES")
        #expect(try await proposedRegion(store: nil).code == "US")
    }

    @MainActor
    @Test("Settings warns only when the chosen country is not the store's")
    func mismatch() async {
        let unitedStates = ViewingRegion(code: "US")
        let sut = StoreCountryModel(repository: FixedStoreCountry(value: .spain))
        #expect(sut.regionToOffer(insteadOf: unitedStates) == nil, "Not known yet")

        await sut.load()
        #expect(sut.regionToOffer(insteadOf: unitedStates) == .spain)
        #expect(sut.regionToOffer(insteadOf: .spain) == nil)

        let unknown = StoreCountryModel(repository: FixedStoreCountry(value: nil))
        await unknown.load()
        #expect(unknown.regionToOffer(insteadOf: unitedStates) == nil)
    }

    private func proposedRegion(store: ViewingRegion?) async throws -> ViewingRegion {
        try await ManageViewerProfile(
            repository: repository(),
            catalog: ViewerProfileTestFixtures.catalog,
            suggestedRegion: ViewingRegion(code: "US"),
            storeCountry: FixedStoreCountry(value: store)
        ).beginFirstOnboarding().region
    }

    private func repository() -> LocalViewerProfileRepositoryAdapter {
        LocalViewerProfileRepositoryAdapter(
            repository: LocalViewerStateRepository(
                fileStore: InMemoryLocalViewerStateFileStore(),
                legacySource: InMemoryLegacyViewerStateSource()
            )
        )
    }
}

private struct FixedStoreCountry: StoreCountryRepository {
    let value: ViewingRegion?

    func region() async -> ViewingRegion? {
        value
    }
}
