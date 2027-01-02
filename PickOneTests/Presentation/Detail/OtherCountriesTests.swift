import Foundation
@testable import PickOne
import Testing

@Suite("Other countries tests")
struct OtherCountriesTests {
    private static let belgium = country("BE", "Netflix")
    private static let unitedStates = country("US", "Hulu", "HBO Max", "Netflix")
    private static let germany = country("DE", "WOW")

    @Test("leaves out the viewer's country and the ones that do not include the movie")
    func excludesOwnCountry() throws {
        let sut = try #require(Self.make([Self.country("ES", "Netflix"), Self.country("FR"), Self.belgium]))

        #expect(sut.countries == [Self.belgium])
    }

    @Test("nothing to show without another country")
    func omittedWithoutCountries() {
        #expect(Self.make([Self.country("ES", "Netflix"), Self.country("FR")]) == nil)
    }

    @Test("a service matches by name, because its ID changes by country")
    func matchesByName() throws {
        let services = [
            StreamingService.disneyPlus,
            StreamingService(providerID: 9, name: "Amazon Prime Video", productOrder: 2),
            StreamingService.netflix,
        ]
        let sut = try #require(Self.make([Self.country("FR", "Prime Video"), Self.belgium], services: services))

        #expect(sut.viewerServices == ["Netflix", "Prime Video"])
        #expect(sut.countries(including: "Prime Video").map(\.region.code) == ["FR"])
    }

    @Test("the row names up to two countries and counts the rest")
    func summary() throws {
        let netflix = ["BE", "US", "FR"].map { Self.country($0, "Netflix") }
        let two = try #require(Self.make(Array(netflix.prefix(2)), services: [.netflix]))
        let three = try #require(Self.make(netflix, services: [.netflix]))
        let none = try #require(Self.make([Self.germany], services: [.netflix]))

        let belgium = Self.belgium.region.localizedName
        let unitedStates = Self.unitedStates.region.localizedName
        #expect(two.summary.count == 1)
        #expect(two.summary.first?.hasPrefix("Netflix: ") == true)
        #expect(two.summary.first?.contains(belgium) == true)
        #expect(two.summary.first?.contains(unitedStates) == true)
        #expect(three.summary.first?.contains("3") == true)
        #expect(three.summary.first?.contains(belgium) == false)
        #expect(none.summary.count == 1)
        #expect(none.summary.first?.contains("Netflix") == false)
    }

    @Test("a service filters the list, and a search looks in every country")
    func filterAndSearch() throws {
        let sut = try #require(Self.make([Self.unitedStates, Self.germany, Self.belgium]))
        let name = Self.germany.region.localizedName

        #expect(Set(sut.matches("", service: "Netflix").map(\.region.code)) == ["BE", "US"])
        #expect(sut.matches("", service: nil).count == 3)
        #expect(sut.matches(" \(name.lowercased()) ", service: "Netflix") == [Self.germany])
        #expect(sut.matches("zzz", service: nil).isEmpty)
        let names = sut.matches("", service: nil).map(\.region.localizedName)
        #expect(names == names.sorted { $0.localizedStandardCompare($1) == .orderedAscending })
    }

    @Test("a country names the viewer's services first")
    func ordersServices() throws {
        let sut = try #require(Self.make([Self.unitedStates]))

        #expect(sut.orderedServices(Self.unitedStates) == ["Netflix", "HBO Max", "Hulu"])
    }

    @Test("Detail shows the countries unless a selected service includes the movie here")
    @MainActor
    func detailShowsOnlyWhenNotIncludedHere() async throws {
        let expected = try #require(Self.make([Self.belgium]))
        let netflix = EligibleStreamingProvider(id: 8, name: "Netflix", logoPath: nil, productOrder: 1)
        let offer = AvailabilityTestFixtures.offer(id: 999)
        let included = AvailabilityTestFixtures.verifiedEvidence(flatrate: [AvailabilityTestFixtures.offer(id: 8)])
        let shown: [AvailabilityOutcome] = [
            .unknown(reason: .regionalEvidenceMissing),
            .ineligible(evidence: AvailabilityTestFixtures.verifiedEvidence(flatrate: [offer])),
            .ineligible(evidence: AvailabilityTestFixtures.verifiedEvidence(rent: [offer], buy: [offer])),
        ]

        for outcome in shown {
            #expect(await Self.detailCountries(expected, outcome: outcome) == expected)
        }
        #expect(await Self.detailCountries(
            expected,
            outcome: .eligible(providers: [netflix], evidence: included)
        ) == nil)
    }

    @MainActor
    private static func detailCountries(
        _ value: OtherCountries,
        outcome: AvailabilityOutcome
    ) async -> OtherCountries? {
        let sut = MovieDetailViewModel(
            movieId: 42,
            getMovieDetail: FailingMovieDetail(),
            getViewerMovieState: NoFeedback(),
            updateViewerMovieState: NoFeedback(),
            checkAvailability: CountriesAvailability(value: value, outcome: outcome),
            preparePlaybackOptions: NoFeedback()
        )

        await sut.load()

        return sut.otherCountries
    }

    private static func country(_ code: String, _ services: String...) -> CountryAvailability {
        CountryAvailability(region: ViewingRegion(code: code), services: services)
    }

    private static func make(
        _ countries: [CountryAvailability],
        services: [StreamingService] = [.netflix, .hboMax]
    ) -> OtherCountries? {
        OtherCountries(countries, context: AvailabilityViewingContext(region: .spain, selectedServices: services))
    }
}

private struct CountriesAvailability: CheckMovieAvailabilityUseCase {
    let value: OtherCountries
    let outcome: AvailabilityOutcome

    func execute(movieID _: Int, policy _: AvailabilityFetchPolicy) -> AvailabilityOutcome {
        outcome
    }

    func otherCountries(movieID _: Int) -> OtherCountries? {
        value
    }
}

private struct NoFeedback: GetViewerMovieStateUseCase, UpdateViewerMovieStateUseCase, PreparePlaybackOptionsUseCase {
    func execute(movieID _: Int) -> ViewerMovieState? {
        nil
    }

    func execute(
        transition _: ViewerMovieStateTransition,
        metadata _: MovieFeedbackMetadata
    ) throws -> ViewerMovieStateChange {
        throw URLError(.unknown)
    }

    func execute(movieID _: Int, currentOutcome _: AvailabilityOutcome) -> PlaybackOptionsPreparation {
        .unavailable
    }
}

private struct FailingMovieDetail: GetMovieDetailUseCase {
    func execute(id _: Int, policy _: CachePolicy) throws -> CacheResult<MovieDetailSnapshot> {
        throw URLError(.unknown)
    }

    func execute(
        id _: Int,
        policy _: CachePolicy,
        contentLocale _: MovieContentLocale
    ) throws -> CacheResult<MovieDetailSnapshot> {
        throw URLError(.unknown)
    }
}
