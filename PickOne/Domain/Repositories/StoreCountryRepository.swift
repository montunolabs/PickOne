/// The country of the viewer's App Store account, where they usually pay for
/// their services. The iPhone's region settings can name another one.
protocol StoreCountryRepository: Sendable {
    /// `nil` when the store does not say or PickOne does not support the country.
    func region() async -> ViewingRegion?
}
