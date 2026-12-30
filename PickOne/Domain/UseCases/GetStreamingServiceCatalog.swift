protocol GetStreamingServiceCatalogUseCase: Sendable {
    func execute(region: ViewingRegion) async throws -> StreamingServiceCatalog
}

/// Loads the services of a region. In the viewer's own region, the ones they
/// already selected stay in the list.
struct GetStreamingServiceCatalog: GetStreamingServiceCatalogUseCase {
    private let catalogRepository: any StreamingServiceCatalogRepository
    private let profileRepository: any ViewerProfileRepository

    init(
        catalogRepository: any StreamingServiceCatalogRepository,
        profileRepository: any ViewerProfileRepository
    ) {
        self.catalogRepository = catalogRepository
        self.profileRepository = profileRepository
    }

    func execute(region: ViewingRegion) async throws -> StreamingServiceCatalog {
        let catalog = try await catalogRepository.catalog(for: region)
        return switch await profileRepository.loadState() {
            case let .completed(profile, _) where profile.region == region:
                catalog.keeping(profile.selectedServices)
            case let .firstOnboarding(draft) where draft.region == region:
                catalog.keeping(draft.selectedServices)
            case .absent, .firstOnboarding, .completed, .recovery:
                catalog
        }
    }
}
