import Foundation

/// The subscription services available in one region.
struct StreamingServiceCatalog: Equatable, Sendable {
    let region: ViewingRegion
    /// The best-known services, shown before the viewer searches.
    let featured: [StreamingService]
    let others: [StreamingService]

    var services: [StreamingService] {
        featured + others
    }

    /// Used when a region's list was never downloaded. `nil` when PickOne
    /// knows no service of the region in advance.
    static func bundled(for region: ViewingRegion) -> StreamingServiceCatalog? {
        guard region == .spain else { return nil }
        return StreamingServiceCatalog(
            region: region,
            featured: StreamingService.pilotServices,
            others: []
        )
    }

    /// Services the viewer already selected stay in the list even when the
    /// source no longer returns them.
    func keeping(_ selected: [StreamingService]) -> StreamingServiceCatalog {
        let known = Set(services.map(\.providerID))
        return StreamingServiceCatalog(
            region: region,
            featured: featured + selected.filter { !known.contains($0.providerID) },
            others: others
        )
    }
}

/// One service as the source lists it, before PickOne decides whether it is a
/// subscription the viewer can select.
struct StreamingServiceListing: Equatable, Sendable {
    let providerID: Int
    let name: String
    let logoPath: String?
    let regionalPriority: Int
}

/// Turns a region's raw provider list into selectable subscriptions.
///
/// The source does not say whether a provider is a subscription, a store, or
/// free. A store that slips through never causes a wrong recommendation,
/// because each movie still needs `flatrate` evidence for a selected service.
enum StreamingServiceCatalogPolicy {
    private static let featuredLimit = 8

    /// Stores and free services. Provider IDs are shared by every region.
    private static let excludedProviderIDs: Set<Int> = [
        2, // Apple TV Store
        10, // Amazon Video
        35, // Rakuten TV
        64, // Filmin Plus
        234, // Arte
        300, // Pluto TV
        538, // Plex
        541, // rtve
        559, // Filmzie
        677, // Eventive
        1771, // Takflix
        1875, // Runtime
        2237, // 3Cat
        2285, // JustWatch TV Free
        2330, // Jolt Film
        2478, // FOUND TV
        2565, // MovieMe
        2620, // CaixaForum+
        2676, // AGalega
        2714, // CanalSurMas
        2765, // Pijama Films
        2782, // Filmtap
        2784, // JustWatch TV Store
        2794, // tot IB3
        2798, // TLMad
    ]

    /// Separately paid channels inside another service, and advertising
    /// variants of a plan that is already listed.
    private static let excludedNameSuffixes = [
        "amazon channel",
        "apple tv channel",
        "roku premium channel",
        "with ads",
    ]

    /// Regions without an entry follow the source's own priority.
    private static let featuredProviderIDs: [ViewingRegion: [Int]] = [
        .spain: [8, 119, 337, 1899, 2241, 63, 1773, 350],
    ]

    static func catalog(
        from listings: [StreamingServiceListing],
        region: ViewingRegion
    ) -> StreamingServiceCatalog? {
        var seen = Set<Int>()
        let selectable = listings
            .sorted { ($0.regionalPriority, $0.providerID) < ($1.regionalPriority, $1.providerID) }
            .filter { isSubscription($0) && seen.insert($0.providerID).inserted }
        guard !selectable.isEmpty else { return nil }

        let featuredIDs = featuredProviderIDs[region]
            ?? selectable.prefix(featuredLimit).map(\.providerID)
        let featured = featuredIDs.enumerated().compactMap { index, id in
            selectable.first { $0.providerID == id }.map { service($0, order: index + 1) }
        }
        let others = selectable
            .filter { !featuredIDs.contains($0.providerID) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .map { service($0, order: featuredIDs.count + 1 + max($0.regionalPriority, 0)) }
        return StreamingServiceCatalog(region: region, featured: featured, others: others)
    }

    private static func isSubscription(_ listing: StreamingServiceListing) -> Bool {
        let name = normalizedName(listing).lowercased()
        return listing.providerID > 0
            && !name.isEmpty
            && !excludedProviderIDs.contains(listing.providerID)
            && !excludedNameSuffixes.contains(where: name.hasSuffix)
    }

    private static func service(
        _ listing: StreamingServiceListing,
        order: Int
    ) -> StreamingService {
        StreamingService(
            providerID: listing.providerID,
            name: normalizedName(listing),
            logoPath: listing.logoPath,
            productOrder: order
        )
    }

    private static func normalizedName(_ listing: StreamingServiceListing) -> String {
        listing.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
