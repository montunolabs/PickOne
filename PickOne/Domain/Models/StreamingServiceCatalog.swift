import Foundation

/// The services available in one region.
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

/// One service as the source lists it, before PickOne decides whether the
/// viewer can select it.
struct StreamingServiceListing: Equatable, Sendable {
    let providerID: Int
    let name: String
    let logoPath: String?
    let regionalPriority: Int
}

/// Turns a region's raw provider list into the services a viewer can select.
///
/// The source does not say whether a provider is a subscription, a store, or
/// free. A store that slips through never causes a wrong recommendation,
/// because each movie still needs evidence that a selected service includes it.
enum StreamingServiceCatalogPolicy {
    private static let featuredLimit = 8

    /// Separately paid channels inside another service, and advertising
    /// variants of a plan that is already listed.
    private static let excludedNameSuffixes = [
        "amazon channel",
        "apple tv channel",
        "roku premium channel",
        "with ads",
    ]

    /// Regions without an entry show the worldwide services first and complete
    /// them with the source's own priority.
    private static let featuredProviderIDs: [ViewingRegion: [Int]] = [
        .spain: [8, 119, 337, 1899, 2241, 63, 1773, 350],
        ViewingRegion(code: "US"): [8, 9, 337, 15, 1899, 386, 2303, 350],
    ]

    /// Netflix, both Prime Video IDs, Disney+, HBO Max, and Apple TV.
    private static let worldwideProviderIDs = [8, 9, 119, 337, 1899, 350]

    static func catalog(
        from listings: [StreamingServiceListing],
        region: ViewingRegion
    ) -> StreamingServiceCatalog? {
        var seen = Set<Int>()
        let selectable = listings
            .sorted { ($0.regionalPriority, $0.providerID) < ($1.regionalPriority, $1.providerID) }
            .filter { isSelectable($0, in: region) && seen.insert($0.providerID).inserted }
        guard !selectable.isEmpty else { return nil }

        let featuredIDs = featuredProviderIDs[region] ?? defaultFeaturedIDs(selectable.map(\.providerID))
        let featured = featuredIDs.enumerated().compactMap { index, id in
            selectable.first { $0.providerID == id }.map { service($0, order: index + 1) }
        }
        let others = selectable
            .filter { !featuredIDs.contains($0.providerID) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .map { service($0, order: featuredIDs.count + 1 + max($0.regionalPriority, 0)) }
        return StreamingServiceCatalog(region: region, featured: featured, others: others)
    }

    /// Free services stay in the full list: the first ones are what most viewers pay for.
    private static func defaultFeaturedIDs(_ available: [Int]) -> [Int] {
        let worldwide = worldwideProviderIDs.filter(available.contains)
        let regional = available.filter { !worldwide.contains($0) && !FreeProviders.ids.contains($0) }
        return Array((worldwide + regional).prefix(featuredLimit))
    }

    private static func isSelectable(_ listing: StreamingServiceListing, in region: ViewingRegion) -> Bool {
        let name = normalizedName(listing).lowercased()
        return listing.providerID > 0
            && !name.isEmpty
            && !StoreProviders.contains(listing.providerID, in: region)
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
