import Foundation

enum AvailabilityMapper {
    static func map(
        response: WatchProvidersResponseDTO,
        region: ViewingRegion
    ) -> RegionalAvailabilityEvidence? {
        guard let regionDTO = response.results[region.code] else {
            return nil
        }

        return RegionalAvailabilityEvidence(
            movieID: response.id,
            region: region,
            watchURL: regionDTO.link,
            flatrate: map(regionDTO.flatrate),
            rent: map(regionDTO.rent),
            buy: map(regionDTO.buy),
            ads: map(regionDTO.ads),
            free: map(regionDTO.free)
        )
    }

    /// Every country that includes the movie, without stores or paid channels.
    static func countries(from response: WatchProvidersResponseDTO) -> [CountryAvailability] {
        response.results.map { code, offers in
            var seen = Set<String>()
            let names = ((offers.flatrate ?? []) + (offers.free ?? []) + (offers.ads ?? []))
                .map(\.providerName)
                .filter { !StreamingServiceName.isChannel($0) }
                .map(StreamingServiceName.normalized)
                .filter { seen.insert($0).inserted }
            return CountryAvailability(region: ViewingRegion(code: code), services: names)
        }
    }

    private static func map(
        _ providers: [WatchProviderDTO]?
    ) -> [ProviderOfferEvidence] {
        (providers ?? []).map {
            ProviderOfferEvidence(
                providerID: $0.providerId,
                sourceName: $0.providerName,
                logoPath: $0.logoPath
            )
        }
    }
}
