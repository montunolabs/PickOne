import Foundation

/// How much a shared genre or theme says about two movies. Rare features say
/// more: many different movies are dramas, few are musicals.
///
/// The shares were measured on 1,376 popular TMDB movies in December 2026. They
/// are part of the engine model: changing them needs a model revision.
enum TasteFeatureWeights {
    private static let unknownShare = 0.01

    private static let genreShares: [Int: Double] = [
        12: 0.23, // Adventure
        14: 0.137, // Fantasy
        16: 0.118, // Animation
        18: 0.318, // Drama
        27: 0.124, // Horror
        28: 0.315, // Action
        35: 0.27, // Comedy
        36: 0.027, // History
        37: 0.007, // Western
        53: 0.256, // Thriller
        80: 0.16, // Crime
        99: 0.092, // Documentary
        878: 0.195, // Science Fiction
        9648: 0.073, // Mystery
        10402: 0.035, // Music
        10749: 0.141, // Romance
        10751: 0.111, // Family
        10752: 0.021, // War
        10770: 0.009, // TV Movie
    ]

    private static let themeShares: [MovieTheme: Double] = [
        .supernaturalHorror: 0.047,
        .psychologicalHorror: 0.017,
        .slasher: 0.009,
        .survival: 0.048,
        .zombies: 0.016,
        .vampiresAndWerewolves: 0.012,
        .bodyHorror: 0.024,
        .monsters: 0.044,
        .psychologicalThriller: 0.043,
        .serialKillers: 0.02,
        .whodunit: 0.03,
        .heists: 0.028,
        .organizedCrime: 0.038,
        .noir: 0.022,
        .revenge: 0.041,
        .hitmen: 0.026,
        .spies: 0.04,
        .politicalThriller: 0.013,
        .trueCrime: 0.012,
        .courtroom: 0.009,
        .superheroes: 0.083,
        .martialArts: 0.024,
        .racing: 0.014,
        .military: 0.033,
        .war: 0.037,
        .timeTravel: 0.031,
        .dystopia: 0.06,
        .space: 0.044,
        .aliens: 0.035,
        .artificialIntelligence: 0.039,
        .magicAndFantasy: 0.068,
        .adventure: 0.037,
        .familyAnimation: 0.078,
        .anime: 0.021,
        .family: 0.11,
        .grief: 0.037,
        .comingOfAge: 0.045,
        .romanticComedy: 0.031,
        .complicatedLove: 0.044,
        .darkComedy: 0.041,
        .music: 0.042,
        .realLives: 0.05,
        .sports: 0.019,
        .lgbt: 0.023,
        .periodDrama: 0.036,
        .introspective: 0.067,
        .friendship: 0.057,
    ]

    /// Genres that decide who a movie is for. Nobody is assumed to like one
    /// without having liked a movie of that genre.
    private static let definingGenreIDs: Set<Int> = [16, 27, 37, 99, 10402, 10749, 10751, 10752]

    static func share(of genre: DecisionGenre) -> Double {
        genreShares[genre.id] ?? unknownShare
    }

    static func weight(of genre: DecisionGenre) -> Double {
        0.25 - log(share(of: genre))
    }

    static func weight(of theme: MovieTheme) -> Double {
        0.1 - log(themeShares[theme] ?? unknownShare)
    }

    static func isDefining(_ genre: DecisionGenre) -> Bool {
        definingGenreIDs.contains(genre.id)
    }
}
