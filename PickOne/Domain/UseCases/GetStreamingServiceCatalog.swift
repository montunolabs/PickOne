protocol GetStreamingServiceCatalogUseCase: Sendable {
    func execute() async throws -> StreamingServiceCatalog
}

/// Loads the services of the viewer's own region. The region comes from the
/// saved profile, so a future account only has to change that profile.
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

    func execute() async throws -> StreamingServiceCatalog {
        switch await profileRepository.loadState() {
            case let .completed(profile, _):
                try await catalogRepository.catalog(for: profile.region)
                    .keeping(profile.selectedServices)
            case let .firstOnboarding(draft):
                try await catalogRepository.catalog(for: .launchDefault)
                    .keeping(draft.selectedServices)
            case .absent, .recovery:
                try await catalogRepository.catalog(for: .launchDefault)
        }
    }
}
