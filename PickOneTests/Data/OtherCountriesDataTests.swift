import Foundation
@testable import PickOne
import Testing

@Suite("Other countries data tests")
struct OtherCountriesDataTests {
    private typealias Fixtures = AvailabilityTestFixtures

    @Test("only what is included counts, under one name for every plan")
    func mapsIncludedServices() {
        let response = Fixtures.responseDTO(results: [
            "BE": Fixtures.regionDTO(
                flatrate: [
                    Fixtures.providerDTO(id: 8, name: "Netflix"),
                    Fixtures.providerDTO(id: 1796, name: "Netflix Standard with Ads"),
                    Fixtures.providerDTO(id: 1825, name: "HBO Max Amazon Channel"),
                ],
                rent: [Fixtures.providerDTO(id: 2, name: "Apple TV Store")],
                buy: [Fixtures.providerDTO(id: 3, name: "Google Play Movies")],
                ads: [Fixtures.providerDTO(id: 300, name: "Pluto TV")],
                free: [Fixtures.providerDTO(id: 541, name: "RTVE ")]
            ),
            "FR": Fixtures.regionDTO(rent: [Fixtures.providerDTO(id: 2, name: "Apple TV Store")]),
        ])

        let countries = AvailabilityMapper.countries(from: response)

        #expect(countries.first { $0.region.code == "BE" }?.services == ["Netflix", "RTVE", "Pluto TV"])
        #expect(countries.first { $0.region.code == "FR" }?.services.isEmpty == true)
    }

    @Test("the countries come from the check's own answer, even without the viewer's country")
    func reusesTheAnswer() async throws {
        let client = CountriesClient(responses: [Self.belgium])
        let sut = DefaultAvailabilityRepository(client: client, clock: SystemAvailabilityClock())

        let evidence = try await sut.getVerifiedEvidence(movieID: 42, region: .spain, policy: .useFreshCache)

        #expect(evidence == nil)
        #expect(await sut.countries(movieID: 42).map(\.region.code) == ["BE"])
        #expect(await sut.countries(movieID: 7).isEmpty)
        #expect(await client.callCount == 1)
    }

    @Test("a failed check leaves no older countries")
    func failureForgetsCountries() async throws {
        let client = CountriesClient(responses: [Self.belgium])
        let sut = DefaultAvailabilityRepository(client: client, clock: SystemAvailabilityClock())
        _ = try await sut.getVerifiedEvidence(movieID: 42, region: .spain, policy: .useFreshCache)

        _ = try? await sut.getVerifiedEvidence(movieID: 42, region: .spain, policy: .reloadIgnoringCache)

        #expect(await client.callCount == 2)
        #expect(await sut.countries(movieID: 42).isEmpty)
    }

    @Test("the use case reads them for the viewer's country and services")
    func useCaseAddsTheContext() async throws {
        let client = CountriesClient(responses: [Self.belgium])
        let sut = CheckMovieAvailability(
            repository: DefaultAvailabilityRepository(client: client, clock: SystemAvailabilityClock()),
            getCurrentViewingContext: SpainWithNetflix()
        )

        _ = try await sut.execute(movieID: 42)

        #expect(await sut.otherCountries(movieID: 42)?.viewerServices == ["Netflix"])
    }

    private static let belgium = Fixtures.responseDTO(results: [
        "BE": Fixtures.regionDTO(flatrate: [Fixtures.providerDTO(id: 8, name: "Netflix")]),
    ])
}

/// Fails once it has no more answers.
private actor CountriesClient: MovieAvailabilityClient {
    private var responses: [WatchProvidersResponseDTO]
    private(set) var callCount = 0

    init(responses: [WatchProvidersResponseDTO]) {
        self.responses = responses
    }

    func getWatchProviders(movieID _: Int) throws -> WatchProvidersResponseDTO {
        callCount += 1
        guard !responses.isEmpty else { throw URLError(.notConnectedToInternet) }
        return responses.removeFirst()
    }
}

private struct SpainWithNetflix: GetCurrentViewingContextUseCase {
    func execute() -> AvailabilityViewingContext {
        AvailabilityViewingContext(region: .spain, selectedServices: [.netflix])
    }
}
