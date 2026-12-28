import Foundation

@MainActor
enum MovieDetailPresentationMapper {
    static func map(snapshot: MovieDetailSnapshot) -> MovieDetailPresentationModel {
        let movie = snapshot.movie
        return MovieDetailPresentationModel(
            id: movie.id,
            title: movie.title,
            releaseYear: movie.releaseYear.map(String.init),
            runtimeText: movie.runtimeFormatted,
            rating: movie.voteCount > 0 ? MovieDisplayText.rating(movie.rating) : nil,
            overview: movie.overview,
            posterURL: ImageURLBuilder.posterURL(path: movie.posterPath, size: .posterLarge),
            backdropURL: ImageURLBuilder.backdropURL(path: movie.backdropPath, size: .backdropLarge),
            similar: snapshot.similar.map { movie in
                SimilarMovieItem(
                    id: movie.id,
                    title: movie.title,
                    posterURL: ImageURLBuilder.posterURL(path: movie.posterPath, size: .posterSmall)
                )
            },
            isSimilarUnavailable: snapshot.isSimilarUnavailable,
            isCreditsUnavailable: snapshot.isCreditsUnavailable,
            directorName: snapshot.director?.name,
            topCastNames: snapshot.topCast.map(\.name)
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
