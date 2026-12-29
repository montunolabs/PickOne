/// The genres a slot can ask for, with TMDB's genre IDs.
enum CalibrationGenre: Int, Sendable {
    case adventure = 12
    case fantasy = 14
    case animation = 16
    case drama = 18
    case horror = 27
    case action = 28
    case comedy = 35
    case history = 36
    case thriller = 53
    case crime = 80
    case scienceFiction = 878
    case mystery = 9648
    case music = 10402
    case romance = 10749
}

/// One position of the calibration catalog and the kind of movie it asks for.
struct CalibrationSlot: Equatable, Sendable {
    enum Language: Equatable, Sendable {
        case any
        /// The main language of the viewer's region.
        case local
        /// Neither English nor the local language.
        case international
    }

    /// Movie age in years, counted back from the day the catalog is built.
    struct Age: Equatable, Sendable {
        let oldest: Int
        let newest: Int

        /// The same period Home recommends from by default.
        static let recent = Age(oldest: 2, newest: 0)
        static let classic = Age(oldest: 36, newest: 22)

        static func upTo(_ years: Int) -> Age {
            Age(oldest: years, newest: 0)
        }

        /// Leaves the last two years to the recent slots.
        static func established(_ years: Int) -> Age {
            Age(oldest: years, newest: 2)
        }
    }

    let genre: CalibrationGenre?
    let age: Age
    var excludedGenres: [CalibrationGenre] = [.animation]
    var language = Language.any
    var allowsSuperheroes = false

    /// The position decides the block: 12 primary, 3 reserve, 6 extension.
    static let ordered: [CalibrationSlot] = [
        CalibrationSlot(genre: .action, age: .recent, allowsSuperheroes: true),
        CalibrationSlot(genre: .comedy, age: .established(12)),
        CalibrationSlot(genre: .drama, age: .established(12)),
        CalibrationSlot(genre: nil, age: .upTo(20), language: .local),
        CalibrationSlot(genre: .animation, age: .upTo(16), excludedGenres: []),
        CalibrationSlot(
            genre: .thriller,
            age: .established(16),
            excludedGenres: [.animation, .action, .scienceFiction]
        ),
        CalibrationSlot(genre: .drama, age: .recent),
        CalibrationSlot(genre: nil, age: .upTo(25), language: .international),
        CalibrationSlot(genre: .horror, age: .established(16)),
        CalibrationSlot(genre: .romance, age: .established(25)),
        CalibrationSlot(genre: .scienceFiction, age: .established(20)),
        CalibrationSlot(genre: nil, age: .classic),
        CalibrationSlot(genre: .comedy, age: .recent),
        CalibrationSlot(genre: .fantasy, age: .established(25)),
        CalibrationSlot(genre: .crime, age: .established(20)),
        CalibrationSlot(genre: .horror, age: .recent),
        CalibrationSlot(genre: .history, age: .established(20)),
        CalibrationSlot(genre: nil, age: .upTo(20), language: .local),
        CalibrationSlot(genre: .adventure, age: .recent),
        CalibrationSlot(genre: .music, age: .established(20)),
        CalibrationSlot(genre: .mystery, age: .established(20)),
    ]

    static func block(at position: Int) -> CalibrationCatalogBlock {
        switch position {
            case ..<CalibrationCatalogValidator.primaryCount:
                .primary
            case ..<(CalibrationCatalogValidator.primaryCount + CalibrationCatalogValidator.reserveCount):
                .reserve
            default:
                .optionalExtension
        }
    }
}

/// Chooses one movie per slot without repeating a movie or a franchise.
struct CalibrationSelection: Sendable {
    /// Only the best-known movies compete for a slot, so the catalog varies
    /// without becoming obscure.
    static let shortlistSize = 6

    private let rankings: [[Int]]

    /// - Parameter candidates: movie IDs per slot, best-known first.
    init(
        candidates: [[Int]],
        ratedMovieIDs: Set<Int>,
        shuffle: ([Int]) -> [Int]
    ) {
        rankings = candidates.map { slot in
            let unrated = slot.filter { !ratedMovieIDs.contains($0) }
            // Rated movies stay last: repeating one beats leaving a slot empty.
            return shuffle(Array(unrated.prefix(Self.shortlistSize)))
                + unrated.dropFirst(Self.shortlistSize)
                + slot.filter(ratedMovieIDs.contains)
        }
    }

    /// Returns `nil` when a slot has no movie left. Movies missing from
    /// `franchises` are taken as standalone until their franchise is known.
    func movieIDs(franchises: [Int: Int]) -> [Int]? {
        var usedMovies: Set<Int> = []
        var usedFranchises: Set<Int> = []
        var selected: [Int] = []
        for ranking in rankings {
            guard let movieID = ranking.first(where: { id in
                !usedMovies.contains(id)
                    && franchises[id].map(usedFranchises.contains) != true
            }) else {
                return nil
            }
            selected.append(movieID)
            usedMovies.insert(movieID)
            if let franchise = franchises[movieID] {
                usedFranchises.insert(franchise)
            }
        }
        return selected
    }
}
