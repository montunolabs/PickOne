/// Services that show their movies without a subscription, with or without
/// advertising. Some ask for a free account or a library card.
///
/// Measured on 2027-01-01 over 1,874 movies in every supported country: each one
/// showed movies for free and included none in a subscription (ADR-017).
/// Provider IDs are shared by every country.
enum FreeProviders {
    static let ids: Set<Int> = [
        19, // NetMovies
        28, // Netzkino
        41, // ITVX
        66, // Nuestro Cine MX
        73, // Tubi TV
        82, // 10
        83, // The CW
        103, // Channel 4
        132, // SBS On Demand
        135, // ABC iview
        207, // The Roku Channel
        219, // ARD Mediathek
        222, // Rai Play
        234, // Arte
        235, // YouTube Free
        246, // 7plus
        300, // Pluto TV
        304, // Joyn
        312, // VRT MAX
        314, // CBC Gem
        323, // Yle Areena
        332, // Fandango at Home Free
        333, // 5
        360, // NPO Start
        392, // wedotv
        395, // TVNZ+
        439, // Shout! Factory TV
        440, // ThreeNow
        442, // NRK TV
        449, // Global TV
        452, // RTPplay
        461, // RTBF Auvio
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
        544, // Libreflix
        559, // Filmzie
        560, // Filmoteket
        572, // RTL Play
        577, // TvIgle
        615, // W4free
        620, // DRTV
        625, // LINE TV
        638, // Public Domain Movies
        1722, // AVA VOBB
        1723, // AVA HBZ
        1724, // AVA CSAL
        1875, // Runtime
        1898, // Amazon MX Player
        1963, // Xumo Play
        1972, // myfilmfriend
        2076, // Wedo TV
        2081, // KiKA
        2211, // 3sat
        2237, // 3Cat
        2239, // FlixHouse
        2285, // JustWatch TV Free
        2302, // Mercado Play
        2409, // Fawesome
        2478, // FOUND TV
        2533, // Mometu
        2620, // CaixaForum+
        2667, // YOW.tv
        2674, // RUV
        2676, // AGalega
        2679, // Amasian TV
        2688, // MĀORI+
        2691, // Tele Quebec
        2693, // Jupiter+
        2710, // LRT Epika
        2714, // CanalSurMas
        2782, // Filmtap
        2791, // JustWatch TV Beta
        2794, // tot IB3
        2798, // TLMad
    ]
}
