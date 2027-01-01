import Foundation

@MainActor
enum AvailabilityPresentationMapper {
    static func map(
        outcome: AvailabilityOutcome
    ) -> MovieAvailabilityViewState {
        switch outcome {
            case let .eligible(providers, evidence):
                .eligible(model(
                    providers.map { provider(id: $0.id, name: $0.name, logoPath: $0.logoPath) },
                    evidence: evidence
                ))
            case let .ineligible(evidence):
                if outcome.watchableEvidence == nil {
                    .ineligible
                } else {
                    .free(model(
                        evidence.regionalEvidence.freeOffers.map {
                            provider(id: $0.providerID, name: $0.sourceName, logoPath: $0.logoPath)
                        },
                        evidence: evidence
                    ))
                }
            case .unknown:
                .unknown
        }
    }

    private static func model(
        _ providers: [AvailabilityProviderPresentationModel],
        evidence: VerifiedAvailabilityEvidence
    ) -> WatchableAvailabilityPresentationModel {
        WatchableAvailabilityPresentationModel(
            providers: providers,
            region: evidence.regionalEvidence.region,
            showsPlaybackOptionsAction: evidence.validTMDBWatchURL != nil
        )
    }

    private static func provider(
        id: Int,
        name: String,
        logoPath: String?
    ) -> AvailabilityProviderPresentationModel {
        AvailabilityProviderPresentationModel(
            id: id,
            name: StreamingService.displayName(for: name),
            logoURL: ImageURLBuilder.providerLogoURL(path: logoPath)
        )
    }
}
