import Foundation

@MainActor
enum MovieDetailPresentationMapper {
    static func map(snapshot: MovieDetailSnapshot) -> MovieDetailPresentationModel {
        let movie = snapshot.movie
        return MovieDetailPresentationModel(
            id: movie.id,
            title: movie.title,
            releaseYear: movie.releaseYear.map(String.init),
            runtimeText: MovieDisplayText.runtime(movie.runtime),
            genresText: MovieDisplayText.genres(movie.genres.map(\.name)),
            rating: movie.voteCount > 0 ? MovieDisplayText.rating(movie.rating) : nil,
            overview: movie.overview,
            posterURL: ImageURLBuilder.posterURL(path: movie.posterPath, size: .posterLarge),
            backdropURL: ImageURLBuilder.backdropURL(path: movie.backdropPath, size: .backdropLarge),
            similar: snapshot.similar.map { movie in
                SimilarMovieItem(
                    id: movie.id,
                    title: movie.title,
                    posterURL: ImageURLBuilder.posterURL(path: movie.posterPath, size: .posterMedium)
                )
            },
            isCreditsUnavailable: snapshot.isCreditsUnavailable,
            directorName: snapshot.director?.name,
            cast: snapshot.topCast.map(castItem),
            trailer: movie.trailer
        )
    }

    private static func castItem(_ person: Person) -> CastItem {
        var character: String?
        if case let .cast(name) = person.role, !name.isEmpty { character = MovieDisplayText.character(name) }
        return CastItem(
            id: person.id,
            name: person.name,
            character: character,
            photoURL: ImageURLBuilder.profileURL(path: person.profilePath)
        )
    }
}

@MainActor
enum MovieFeedbackPresentationMapper {
    static func map(state: ViewerMovieState?) -> MovieFeedbackPresentationModel {
        MovieFeedbackPresentationModel(
            reaction: state?.reaction,
            isWatched: state?.watchState.isWatched ?? false,
            isNotInterested: state?.isNotInterested ?? false,
            isInWatchlist: state?.watchlistIntent != nil
        )
    }
}
