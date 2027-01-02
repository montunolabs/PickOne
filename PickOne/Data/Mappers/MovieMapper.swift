import Foundation

enum MovieMapper {
    private static let topCastLimit = 12

    static func mapSummary(from dto: MovieListItemDTO) -> MovieSummary {
        MovieSummary(
            id: dto.id,
            title: dto.title,
            posterPath: dto.posterPath,
            releaseYear: year(from: dto.releaseDate),
            rating: dto.voteAverage ?? 0
        )
    }

    static func mapDetail(from dto: MovieDetailDTO, contentLocale: MovieContentLocale = .english) -> Movie {
        let localizedTitle = dto.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let originalTitle = dto.originalTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return Movie(
            id: dto.id,
            title: localizedTitle.isEmpty ? originalTitle : localizedTitle,
            originalTitle: originalTitle.isEmpty ? localizedTitle : originalTitle,
            overview: dto.overview ?? "",
            releaseDate: date(from: dto.releaseDate),
            // TMDB sends 0 for a new movie whose runtime is not known yet.
            runtime: dto.runtime.flatMap { $0 > 0 ? $0 : nil },
            rating: dto.voteAverage ?? 0,
            voteCount: dto.voteCount ?? 0,
            posterPath: dto.posterPath,
            backdropPath: dto.backdropPath,
            genres: (dto.genres ?? []).map { Genre(id: $0.id, name: $0.name) },
            tagline: dto.tagline,
            trailer: MovieTrailerMapper.trailer(from: dto.videos?.results ?? [], contentLocale: contentLocale)
        )
    }

    static func mapCredits(from dto: CreditsResponseDTO) -> Credits {
        let director = dto.crew.first { $0.job?.lowercased() == "director" }
        let directorPerson = director.map {
            Person(
                id: $0.id,
                name: $0.name,
                profilePath: $0.profilePath,
                role: .director
            )
        }

        // One person can be listed once per character.
        var seen = Set<Int>()
        let topCast = dto.cast
            .sorted { ($0.order ?? 999) < ($1.order ?? 999) }
            .filter { seen.insert($0.id).inserted }
            .prefix(topCastLimit)
            .map { cast in
                Person(
                    id: cast.id,
                    name: cast.name,
                    profilePath: cast.profilePath,
                    role: .cast(character: cast.character ?? "")
                )
            }

        return Credits(director: directorPerson, topCast: topCast)
    }

    private static func date(from value: String?) -> Date? {
        guard let value, !value.isEmpty else { return nil }
        return dateFormatter.date(from: value)
    }

    private static func year(from value: String?) -> Int? {
        guard let value, let date = dateFormatter.date(from: value) else { return nil }
        return Calendar.current.component(.year, from: date)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
