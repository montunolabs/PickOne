import Foundation

@MainActor
enum AvailabilityPresentationMapper {
    static func map(
        outcome: AvailabilityOutcome
    ) -> MovieAvailabilityViewState {
        switch outcome {
            case let .eligible(providers, evidence):
                .eligible(
                    EligibleAvailabilityPresentationModel(
                        providers: providers.map {
                            AvailabilityProviderPresentationModel(
                                id: $0.id,
                                name: StreamingService.displayName(for: $0.name),
                                logoURL: ImageURLBuilder.providerLogoURL(
                                    path: $0.logoPath
                                )
                            )
                        },
                        region: evidence.regionalEvidence.region,
                        showsPlaybackOptionsAction:
                        evidence.validTMDBWatchURL != nil
                    )
                )
            case .ineligible:
                .ineligible
            case .unknown:
                .unknown
        }
    }
}
