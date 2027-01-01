/// Providers that sell or rent movies. A viewer cannot select them: TMDB Discover
/// does not tie a service to its kind of offer, so a selected store fills Home's
/// candidates with movies that need a payment. With Netflix and Rakuten TV in
/// Spain, 18 of 60 candidates were watchable; with Netflix alone, all of them.
///
/// Measured on 2026-12-29 over 2,836 movies in every supported country, and
/// separated from the free services on 2027-01-01 (ADR-017). Provider IDs are
/// shared by every country.
enum StoreProviders {
    static func contains(_ providerID: Int, in region: ViewingRegion) -> Bool {
        ids.contains(providerID)
            || (providerID == plexID && plexStoreRegionCodes.contains(region.code))
    }

    /// Plex is free everywhere, but it also rents movies in these countries.
    private static let plexID = 538
    private static let plexStoreRegionCodes: Set<String> = ["CA", "US"]

    private static let ids: Set<Int> = [
        2, // Apple TV Store
        3, // Google Play Movies
        7, // Fandango At Home
        10, // Amazon Video
        20, // maxdome Store
        33, // Alleskino
        35, // Rakuten TV
        40, // CHILI
        58, // Canal VOD
        61, // Orange VOD
        64, // Filmin Plus
        71, // Pathé Thuis
        130, // Sky Store
        133, // Videobuster
        140, // CosmoGo
        178, // MagentaTV
        189, // Curzon Home Cinema
        349, // Kino on Demand
        423, // Blockbuster
        426, // SF Anytime
        436, // Fetch TV
        451, // Picl
        486, // Spectrum On Demand
        562, // MovieSaints
        677, // Eventive
        697, // meJane
        1771, // Takflix
        1856, // Magenta TV
        1993, // Videoload
        2102, // Premiery Canal+
        2207, // Verleihshop
        2209, // Freenet meinVOD
        2286, // VIVA by videofutur
        2307, // Premiere Max
        2330, // Jolt Film
        2565, // MovieMe
        2601, // Pathé Home
        2669, // Pilot WP
        2671, // ARTE VOD
        2765, // Pijama Films
        2784, // JustWatch TV Store
        2799, // Eye Film Player
    ]
}
