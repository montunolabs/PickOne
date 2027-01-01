import Observation

/// Knows the App Store account's country, to tell a viewer who gets another
/// country's movies.
@MainActor
@Observable
final class StoreCountryModel {
    private let repository: (any StoreCountryRepository)?
    private var storeRegion: ViewingRegion?

    init(repository: (any StoreCountryRepository)?) {
        self.repository = repository
    }

    func load() async {
        storeRegion = await repository?.region()
    }

    /// `nil` when the chosen country is the store's, or the store's is unknown.
    func regionToOffer(insteadOf region: ViewingRegion) -> ViewingRegion? {
        storeRegion == region ? nil : storeRegion
    }
}
