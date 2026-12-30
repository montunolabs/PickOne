/// What a movie is about, beyond its genres. Themes come from TMDB keywords.
///
/// Raw values are stored with a Decision Set. Do not rename them.
enum MovieTheme: String, CaseIterable, Sendable {
    case supernaturalHorror
    case psychologicalHorror
    case slasher
    case survival
    case zombies
    case vampiresAndWerewolves
    case bodyHorror
    case monsters
    case psychologicalThriller
    case serialKillers
    case whodunit
    case heists
    case organizedCrime
    case noir
    case revenge
    case hitmen
    case spies
    case politicalThriller
    case trueCrime
    case courtroom
    case superheroes
    case martialArts
    case racing
    case military
    case war
    case timeTravel
    case dystopia
    case space
    case aliens
    case artificialIntelligence
    case magicAndFantasy
    case adventure
    case familyAnimation
    case anime
    case family
    case grief
    case comingOfAge
    case romanticComedy
    case complicatedLove
    case darkComedy
    case music
    case realLives
    case sports
    case lgbt
    case periodDrama
    case introspective
    case friendship

    /// Whether the theme alone tells the viewer why a movie fits. "Family" or
    /// "Revenge" fit too many different movies to be a reason.
    var isSpecific: Bool {
        switch self {
            case .survival,
                 .revenge,
                 .military,
                 .family,
                 .grief,
                 .comingOfAge,
                 .music,
                 .realLives,
                 .introspective,
                 .friendship:
                false
            default:
                true
        }
    }
}

/// A TMDB keyword that belongs to a theme.
struct ThemeKeyword: Hashable, Sendable {
    let id: Int
    let theme: MovieTheme
}

protocol MovieThemeRepository: Sendable {
    func getThemeKeywords(movieID: Int) async throws -> Set<ThemeKeyword>
}

extension MovieThemeRepository {
    /// Themes refine a recommendation but are not required: without them the
    /// engine still compares genres.
    func themeKeywordsIfAvailable(movieID: Int) async -> Set<ThemeKeyword> {
        await (try? getThemeKeywords(movieID: movieID)) ?? []
    }
}
