/// Groups TMDB keywords into themes. Keywords about mood, release or format,
/// such as "sequel" or "aftercreditsstinger", belong to no theme.
enum MovieThemeMapper {
    static func map(_ dto: MovieKeywordsDTO) -> Set<ThemeKeyword> {
        Set(dto.keywords.compactMap { keyword in
            themesByKeyword[keyword.name.lowercased()].map {
                ThemeKeyword(id: keyword.id, theme: $0)
            }
        })
    }

    private static let themesByKeyword: [String: MovieTheme] = Dictionary(
        vocabulary.flatMap { theme, keywords in keywords.map { ($0, theme) } },
        uniquingKeysWith: { first, _ in first }
    )

    private static let vocabulary: [MovieTheme: [String]] = [
        .supernaturalHorror: [
            "supernatural horror", "demon", "possession", "demonic possession", "exorcism",
            "haunted house", "evil spirit", "ghost", "curse", "paranormal", "haunting", "witchcraft",
        ],
        .psychologicalHorror: [
            "psychological horror", "folk horror", "elevated horror",
        ],
        .slasher: [
            "slasher", "masked killer", "killing spree", "masked maniac",
        ],
        .survival: [
            "survival", "survival horror", "stranded", "escape", "trapped", "castaway",
        ],
        .zombies: [
            "zombie", "zombie apocalypse", "infection", "outbreak",
        ],
        .vampiresAndWerewolves: [
            "vampire", "werewolf",
        ],
        .bodyHorror: [
            "body horror", "mutation", "gore",
        ],
        .monsters: [
            "creature", "monster", "kaiju", "giant monster", "creature feature", "shark", "dinosaur",
        ],
        .psychologicalThriller: [
            "psychological thriller", "manipulation", "gaslighting", "obsession", "mind game", "stalker",
        ],
        .serialKillers: [
            "serial killer", "psychopath",
        ],
        .whodunit: [
            "whodunit", "murder mystery", "amateur detective", "murder investigation", "missing person",
        ],
        .heists: [
            "heist", "robbery", "bank robbery", "bank heist", "thief",
        ],
        .organizedCrime: [
            "gangster", "organized crime", "mafia", "drug dealer", "drug cartel", "crime family",
            "mobster",
        ],
        .noir: [
            "neo-noir", "film noir",
        ],
        .revenge: [
            "revenge", "vigilante",
        ],
        .hitmen: [
            "assassin", "hitman", "bounty hunter",
        ],
        .spies: [
            "spy", "espionage", "secret agent", "central intelligence agency (cia)", "undercover", "fbi",
            "cia",
        ],
        .politicalThriller: [
            "political thriller", "political conspiracy", "politics",
        ],
        .trueCrime: [
            "true crime", "based on true crime",
        ],
        .courtroom: [
            "courtroom", "trial", "lawyer", "courtroom drama",
        ],
        .superheroes: [
            "superhero", "super power", "masked superhero", "superhero team", "supervillain",
            "marvel cinematic universe (mcu)", "dc extended universe (dceu)", "mutant", "superhuman",
        ],
        .martialArts: [
            "martial arts", "kung fu", "hand to hand combat", "samurai", "mixed martial arts",
        ],
        .racing: [
            "car race", "street race", "formula one (f1)", "auto racing", "car chase", "motorsport",
        ],
        .military: [
            "military", "army", "soldier", "fighter pilot", "airplane", "aviation", "u.s. navy",
            "navy seal",
        ],
        .war: [
            "world war ii", "nazi", "war", "vietnam war", "battle", "holocaust (shoah)", "world war i",
        ],
        .timeTravel: [
            "time travel", "time loop", "parallel universe", "multiverse", "alternate reality",
        ],
        .dystopia: [
            "dystopia", "post-apocalyptic future", "apocalypse", "end of the world", "cyberpunk",
            "totalitarianism",
        ],
        .space: [
            "space", "space travel", "spacecraft", "astronaut", "space opera", "alien planet",
            "space station", "outer space", "wormhole",
        ],
        .aliens: [
            "alien", "alien invasion", "alien life-form", "first contact",
        ],
        .artificialIntelligence: [
            "artificial intelligence (a.i.)", "robot", "android", "man vs machine", "cyborg",
        ],
        .magicAndFantasy: [
            "magic", "wizard", "witch", "dragon", "fantasy world", "high fantasy", "sword and sorcery",
            "elves", "kingdom", "fairy tale", "princess", "enchant",
        ],
        .adventure: [
            "treasure hunt", "quest", "pirate", "adventurer", "exotic island", "jungle", "archaeologist",
            "expedition",
        ],
        .familyAnimation: [
            "pixar", "3d animation", "anthropomorphism", "cartoon", "talking animal", "based on toy",
            "toy comes to life",
        ],
        .anime: [
            "anime", "based on manga", "shounen",
        ],
        .family: [
            "family", "family relationships", "father daughter relationship", "father son relationship",
            "mother daughter relationship", "mother son relationship", "parent child relationship",
            "dysfunctional family", "siblings", "sibling relationship", "sister sister relationship",
        ],
        .grief: [
            "grief", "loss of loved one", "loss of child", "mourning", "death of father",
            "death of mother", "widow",
        ],
        .comingOfAge: [
            "coming of age", "teenager", "high school", "first love", "adolescence", "teenage girl",
        ],
        .romanticComedy: [
            "romcom", "romantic comedy", "wedding", "fake relationship", "meet cute",
        ],
        .complicatedLove: [
            "forbidden love", "romantic drama", "infidelity", "star crossed lovers", "love triangle",
            "teenage romance", "love affair", "marriage crisis", "relationship", "breakup",
        ],
        .darkComedy: [
            "dark comedy", "satire", "black comedy", "social satire", "farcical", "class differences",
            "rich poor", "wealth",
        ],
        .music: [
            "musical", "musician", "singer", "biopic music", "music", "jazz", "pop star", "rock star",
            "music history", "price of fame", "singer-songwriter",
        ],
        .realLives: [
            "biography", "based on true story", "based on memoir or autobiography",
        ],
        .sports: [
            "sports", "boxing", "football (soccer)", "basketball", "tennis", "baseball",
        ],
        .lgbt: [
            "lgbt", "gay theme", "lesbian relationship", "queer", "lesbian",
        ],
        .periodDrama: [
            "period drama", "19th century", "18th century", "historical fiction", "victorian england",
            "costume drama",
        ],
        .introspective: [
            "introspective", "intimate", "loneliness", "melancholy", "psychological drama", "reflective",
            "philosophical", "existentialism", "filmmaking", "artist", "writer", "painter",
        ],
        .friendship: [
            "friendship", "unlikely friendship", "male friendship", "female friendship", "buddy",
            "best friend",
        ],
    ]
}
