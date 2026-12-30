/// Stores and free services that TMDB lists next to the subscriptions. A viewer
/// gains nothing by selecting them, because PickOne only recommends movies
/// included in a subscription.
///
/// Measured on 2026-12-29 over 2,836 movies in every supported country: each one
/// sold, rented, or showed at least 20 movies for free and included none in a
/// subscription. The rest come from the review of Spain's list (ADR-017).
/// Provider IDs are shared by every country.
enum NonSubscriptionProviders {
    static let ids: Set<Int> = [
        2, // Apple TV Store
        3, // Google Play Movies
        7, // Fandango At Home
        10, // Amazon Video
        19, // NetMovies
        20, // maxdome Store
        28, // Netzkino
        33, // Alleskino
        35, // Rakuten TV
        40, // CHILI
        41, // ITVX
        58, // Canal VOD
        61, // Orange VOD
        64, // Filmin Plus
        71, // Pathé Thuis
        73, // Tubi TV
        82, // 10
        83, // The CW
        103, // Channel 4
        130, // Sky Store
        132, // SBS On Demand
        133, // Videobuster
        135, // ABC iview
        140, // CosmoGo
        178, // MagentaTV
        189, // Curzon Home Cinema
        207, // The Roku Channel
        222, // Rai Play
        234, // Arte
        235, // YouTube Free
        246, // 7plus
        300, // Pluto TV
        304, // Joyn
        312, // VRT MAX
        314, // CBC Gem
        332, // Fandango at Home Free
        333, // 5
        349, // Kino on Demand
        392, // wedotv
        395, // TVNZ+
        423, // Blockbuster
        426, // SF Anytime
        436, // Fetch TV
        439, // Shout! Factory TV
        440, // ThreeNow
        449, // Global TV
        451, // Picl
        461, // RTBF Auvio
        486, // Spectrum On Demand
        493, // SVT Play
        496, // Cineasterna
        511, // iWant
        515, // MX Player
        522, // Popcorntimes
        537, // ZDF
        538, // Plex
        539, // Viddla
        541, // rtve
        542, // filmfriend
        559, // Filmzie
        560, // Filmoteket
        562, // MovieSaints
        572, // RTL Play
        577, // TvIgle
        620, // DRTV
        625, // LINE TV
        638, // Public Domain Movies
        677, // Eventive
        697, // meJane
        1724, // AVA CSAL
        1771, // Takflix
        1856, // Magenta TV
        1875, // Runtime
        1898, // Amazon MX Player
        1963, // Xumo Play
        1993, // Videoload
        2102, // Premiery Canal+
        2207, // Verleihshop
        2209, // Freenet meinVOD
        2237, // 3Cat
        2239, // FlixHouse
        2285, // JustWatch TV Free
        2286, // VIVA by videofutur
        2302, // Mercado Play
        2307, // Premiere Max
        2330, // Jolt Film
        2409, // Fawesome
        2478, // FOUND TV
        2533, // Mometu
        2565, // MovieMe
        2601, // Pathé Home
        2620, // CaixaForum+
        2667, // YOW.tv
        2669, // Pilot WP
        2671, // ARTE VOD
        2676, // AGalega
        2679, // Amasian TV
        2688, // MĀORI+
        2691, // Tele Quebec
        2714, // CanalSurMas
        2765, // Pijama Films
        2782, // Filmtap
        2784, // JustWatch TV Store
        2791, // JustWatch TV Beta
        2794, // tot IB3
        2798, // TLMad
        2799, // Eye Film Player
    ]
}
