import Foundation

enum DecisionCandidateMapper {
    static func map(_ dto: DecisionCandidateItemDTO) -> DecisionCandidateSeed? {
        let genres = (dto.genreIds ?? [])
            .filter { $0 > 0 }
            .map { DecisionGenre(id: $0) }
        return DecisionCandidateSeed(
            movieID: dto.id,
            localizedTitle: dto.title,
            posterPath: dto.posterPath,
            backdropPath: dto.backdropPath,
            genres: Set(genres),
            mainGenres: Set(genres.prefix(DecisionGenre.mainCount)),
            releaseYear: releaseYear(from: dto.releaseDate),
            releaseDate: dto.releaseDate.flatMap {
                try? Date($0, strategy: .iso8601.year().month().day())
            },
            voteAverage: dto.voteAverage,
            voteCount: dto.voteCount
        )
    }

    private static func releaseYear(from releaseDate: String?) -> Int? {
        guard
            let releaseDate,
            let year = Int(releaseDate.prefix(4)),
            year > 0
        else {
            return nil
        }
        return year
    }
}
