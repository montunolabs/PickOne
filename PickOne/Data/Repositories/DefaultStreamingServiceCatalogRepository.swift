import Foundation

/// Serves a region's services from a recent download, then the network, then
/// an older download, and finally the services bundled with the app.
struct DefaultStreamingServiceCatalogRepository: StreamingServiceCatalogRepository {
    static let freshnessInterval: TimeInterval = 7 * 24 * 60 * 60

    private let remote: any StreamingServiceRemoteSource
    private let cache: any StreamingServiceCacheStore
    private let now: @Sendable () -> Date

    init(
        remote: any StreamingServiceRemoteSource,
        cache: any StreamingServiceCacheStore,
        now: @escaping @Sendable () -> Date = Date.init
    ) {
        self.remote = remote
        self.cache = cache
        self.now = now
    }

    func catalog(for region: ViewingRegion) async throws -> StreamingServiceCatalog {
        let cached = cachedCatalog(for: region)
        if let cached, cached.isFresh {
            return cached.catalog
        }
        do {
            let listings = try await remote.listings(for: region)
            try Task.checkCancellation()
            if let catalog = StreamingServiceCatalogPolicy.catalog(from: listings, region: region) {
                save(listings, for: region)
                return catalog
            }
        } catch {
            try Task.checkCancellation()
        }
        guard let fallback = cached?.catalog ?? .bundled(for: region) else {
            throw StreamingServiceCatalogError.unavailable
        }
        return fallback
    }

    private func cachedCatalog(
        for region: ViewingRegion
    ) -> (catalog: StreamingServiceCatalog, isFresh: Bool)? {
        guard
            let data = try? cache.read(region: region),
            let dto = try? JSONDecoder().decode(CachedStreamingServicesDTO.self, from: data),
            dto.schemaVersion == CachedStreamingServicesDTO.schemaVersion,
            dto.regionCode == region.code,
            let catalog = StreamingServiceCatalogPolicy.catalog(
                from: dto.listings.map {
                    StreamingServiceListing(
                        providerID: $0.providerID,
                        name: $0.name,
                        logoPath: $0.logoPath,
                        regionalPriority: $0.regionalPriority
                    )
                },
                region: region
            )
        else {
            return nil
        }
        let age = now().timeIntervalSince(dto.fetchedAt)
        return (catalog, (0 ... Self.freshnessInterval).contains(age))
    }

    /// The list is still usable when it cannot be saved; it is only downloaded
    /// again next time.
    private func save(_ listings: [StreamingServiceListing], for region: ViewingRegion) {
        let dto = CachedStreamingServicesDTO(
            schemaVersion: CachedStreamingServicesDTO.schemaVersion,
            regionCode: region.code,
            fetchedAt: now(),
            listings: listings.map {
                .init(
                    providerID: $0.providerID,
                    name: $0.name,
                    logoPath: $0.logoPath,
                    regionalPriority: $0.regionalPriority
                )
            }
        )
        guard let data = try? JSONEncoder().encode(dto) else { return }
        try? cache.replace(data, region: region)
    }
}
