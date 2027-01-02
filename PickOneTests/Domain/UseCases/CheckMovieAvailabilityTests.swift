import Foundation
@testable import PickOne
import Testing

@Suite("CheckMovieAvailability tests")
struct CheckMovieAvailabilityTests {
    @Test("exact selected flatrate provider is eligible")
    func exactFlatrateMatchIsEligible() async throws {
        let evidence = AvailabilityTestFixtures.verifiedEvidence(
            flatrate: [AvailabilityTestFixtures.offer(id: 8)]
        )
        let sut = makeSUT(evidence: evidence)

        let outcome = try await sut.execute(movieID: 42)

        guard case let .eligible(providers, _) = outcome else {
            Issue.record("Expected eligible")
            return
        }
        #expect(providers.map(\.id) == [8])
        #expect(providers.first?.name == "Netflix")
    }

    @Test("returns every match in product order and deduplicates IDs")
    func ordersAndDeduplicatesProviders() async throws {
        let evidence = AvailabilityTestFixtures.verifiedEvidence(
            flatrate: [
                AvailabilityTestFixtures.offer(id: 1899, name: "Source Max"),
                AvailabilityTestFixtures.offer(id: 8, name: "Source Netflix"),
                AvailabilityTestFixtures.offer(id: 119),
                AvailabilityTestFixtures.offer(id: 8, logoPath: "/duplicate.png"),
                AvailabilityTestFixtures.offer(id: 337),
            ]
        )
        let sut = makeSUT(evidence: evidence)

        let outcome = try await sut.execute(movieID: 42)

        guard case let .eligible(providers, _) = outcome else {
            Issue.record("Expected eligible")
            return
        }
        #expect(providers.map(\.id) == [8, 119, 337, 1899])
        #expect(
            providers.map(\.name)
                == ["Netflix", "Amazon Prime Video", "Disney Plus", "HBO Max"]
        )
    }

    @Test("a movie a selected service only rents or sells is ineligible")
    func storeOffersAreIneligible() async throws {
        let sut = makeSUT(evidence: AvailabilityTestFixtures.verifiedEvidence(
            rent: [AvailabilityTestFixtures.offer(id: 8)],
            buy: [AvailabilityTestFixtures.offer(id: 119)]
        ))

        guard case .ineligible = try await sut.execute(movieID: 42) else {
            Issue.record("Expected ineligible")
            return
        }
    }

    @Test("a movie a selected service shows for free or with ads is eligible")
    func freeOffersAreEligible() async throws {
        let sut = makeSUT(evidence: AvailabilityTestFixtures.verifiedEvidence(
            ads: [AvailabilityTestFixtures.offer(id: 337), AvailabilityTestFixtures.offer(id: 1899)],
            free: [AvailabilityTestFixtures.offer(id: 1899), AvailabilityTestFixtures.offer(id: 541)]
        ))

        guard case let .eligible(providers, _) = try await sut.execute(movieID: 42) else {
            Issue.record("Expected eligible")
            return
        }
        #expect(providers.map(\.id) == [337, 1899], "541 is free but the viewer did not select it")
    }

    @Test("flatrate remains eligible when also present in another category")
    func flatrateWinsOverOtherCategory() async throws {
        let offer = AvailabilityTestFixtures.offer(id: 8)
        let evidence = VerifiedAvailabilityEvidence(
            regionalEvidence: AvailabilityTestFixtures.regionalEvidence(
                flatrate: [offer],
                rent: [offer]
            ),
            verifiedAt: AvailabilityTestFixtures.now
        )
        let sut = makeSUT(evidence: evidence)

        let outcome = try await sut.execute(movieID: 42)

        guard case .eligible = outcome else {
            Issue.record("Expected eligible")
            return
        }
    }

    @Test("a selected service outside the pilot four is eligible")
    func downloadedServiceIsEligible() async throws {
        let filmin = StreamingService(providerID: 63, name: "Filmin", productOrder: 6)
        let sut = makeSUT(
            evidence: AvailabilityTestFixtures.verifiedEvidence(
                flatrate: [AvailabilityTestFixtures.offer(id: 63)]
            ),
            context: AvailabilityViewingContext(region: .spain, selectedServices: [filmin])
        )

        let outcome = try await sut.execute(movieID: 42)

        guard case let .eligible(providers, _) = outcome else {
            Issue.record("Expected eligible")
            return
        }
        #expect(providers.map(\.name) == ["Filmin"])
    }

    @Test("unselected providers are ineligible")
    func unselectedAreIneligible() async throws {
        let evidence = AvailabilityTestFixtures.verifiedEvidence(
            flatrate: [
                AvailabilityTestFixtures.offer(id: 337),
                AvailabilityTestFixtures.offer(id: 999),
            ]
        )
        let context = AvailabilityViewingContext(
            region: .spain,
            selectedServices: [.netflix]
        )
        let sut = makeSUT(evidence: evidence, context: context)

        let outcome = try await sut.execute(movieID: 42)

        guard case .ineligible = outcome else {
            Issue.record("Expected ineligible")
            return
        }
    }

    @Test("missing regional evidence is unknown and fails closed")
    func missingEvidenceIsUnknown() async throws {
        let sut = makeSUT(evidence: nil)

        let outcome = try await sut.execute(movieID: 42)

        #expect(
            outcome == .unknown(reason: .regionalEvidenceMissing)
        )
        #expect(outcome.isEligibleForRecommendation == false)
    }

    @Test("repository failure is unknown")
    func failureIsUnknown() async throws {
        let repository = MockAvailabilityRepository(mode: .failure)
        let sut = CheckMovieAvailability(
            repository: repository,
            getCurrentViewingContext: StaticViewingContext(context: spainPilotContext)
        )

        let outcome = try await sut.execute(movieID: 42)

        #expect(outcome == .unknown(reason: .verificationFailed))
    }

    @Test("cancellation propagates")
    func cancellationPropagates() async {
        let repository = MockAvailabilityRepository(mode: .cancelled)
        let sut = CheckMovieAvailability(
            repository: repository,
            getCurrentViewingContext: StaticViewingContext(context: spainPilotContext)
        )

        await #expect(throws: CancellationError.self) {
            try await sut.execute(movieID: 42)
        }
    }

    private func makeSUT(
        evidence: VerifiedAvailabilityEvidence?,
        context: AvailabilityViewingContext = spainPilotContext
    ) -> CheckMovieAvailability {
        CheckMovieAvailability(
            repository: MockAvailabilityRepository(
                mode: .evidence(evidence)
            ),
            getCurrentViewingContext: StaticViewingContext(context: context)
        )
    }
}

private let spainPilotContext = AvailabilityViewingContext(
    region: .spain,
    selectedServices: StreamingService.pilotServices
)

private struct StaticViewingContext: GetCurrentViewingContextUseCase {
    let context: AvailabilityViewingContext

    func execute() async throws -> AvailabilityViewingContext {
        context
    }
}

private actor MockAvailabilityRepository: AvailabilityRepository {
    enum Mode: Sendable {
        case evidence(VerifiedAvailabilityEvidence?)
        case failure
        case cancelled
    }

    private let mode: Mode

    init(mode: Mode) {
        self.mode = mode
    }

    func countries(movieID _: Int) -> [CountryAvailability] {
        []
    }

    func getVerifiedEvidence(
        movieID: Int,
        region: ViewingRegion,
        policy: AvailabilityFetchPolicy
    ) async throws -> VerifiedAvailabilityEvidence? {
        switch mode {
            case let .evidence(evidence):
                evidence
            case .failure:
                throw TestAvailabilityError.failed
            case .cancelled:
                throw CancellationError()
        }
    }
}

private enum TestAvailabilityError: Error {
    case failed
}
