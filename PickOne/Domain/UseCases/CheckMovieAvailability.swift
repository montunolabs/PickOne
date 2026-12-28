import Foundation

protocol CheckMovieAvailabilityUseCase: Sendable {
    func execute(
        movieID: Int,
        policy: AvailabilityFetchPolicy
    ) async throws -> AvailabilityOutcome
}

struct CheckMovieAvailability: CheckMovieAvailabilityUseCase {
    private let repository: AvailabilityRepository
    private let getCurrentViewingContext: GetCurrentViewingContextUseCase

    init(
        repository: AvailabilityRepository,
        getCurrentViewingContext: GetCurrentViewingContextUseCase
    ) {
        self.repository = repository
        self.getCurrentViewingContext = getCurrentViewingContext
    }

    func execute(
        movieID: Int,
        policy: AvailabilityFetchPolicy = .useFreshCache
    ) async throws -> AvailabilityOutcome {
        let context: AvailabilityViewingContext
        do {
            context = try await getCurrentViewingContext.execute()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return .unknown(reason: .viewingContextUnavailable)
        }

        do {
            guard let evidence = try await repository.getVerifiedEvidence(
                movieID: movieID,
                region: context.region,
                policy: policy
            ) else {
                return .unknown(reason: .regionalEvidenceMissing)
            }
            return DecisionAvailabilityEvaluator().evaluate(
                evidence,
                context: context
            )
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return .unknown(reason: .verificationFailed)
        }
    }
}

struct DecisionAvailabilityEvaluator: Sendable {
    func evaluate(
        _ evidence: VerifiedAvailabilityEvidence,
        context: AvailabilityViewingContext
    ) -> AvailabilityOutcome {
        guard
            evidence.regionalEvidence.movieID > 0,
            evidence.regionalEvidence.region == context.region
        else {
            return .unknown(reason: .regionalEvidenceMissing)
        }

        let selectedByID = Dictionary(
            context.selectedServices.map { ($0.providerID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var matchedIDs = Set<Int>()
        var providers: [EligibleStreamingProvider] = []

        for offer in evidence.regionalEvidence.flatrate {
            guard
                let service = selectedByID[offer.providerID],
                matchedIDs.insert(offer.providerID).inserted
            else {
                continue
            }
            providers.append(
                EligibleStreamingProvider(
                    id: service.providerID,
                    name: service.name,
                    logoPath: offer.logoPath,
                    productOrder: service.productOrder
                )
            )
        }

        providers.sort { ($0.productOrder, $0.id) < ($1.productOrder, $1.id) }

        if providers.isEmpty {
            return .ineligible(evidence: evidence)
        }
        return .eligible(providers: providers, evidence: evidence)
    }
}
