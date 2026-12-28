import SwiftUI

struct MyMoviesItemPresentation: Identifiable, Equatable {
    let id: Int
    let title: String
    let releaseYear: String?
    let posterURL: URL?
    var status: MovieCardStatus?
    var filters: Set<MyMoviesFilter> = [.all]
    var hasPickOneProvenance = false
}

enum MyMoviesFilter: CaseIterable {
    case all
    case rated
    case watched
    case notInterested

    var title: LocalizedStringKey {
        switch self {
            case .all: "All"
            case .rated: "Rated"
            case .watched: "Seen"
            case .notInterested: "Dismissed"
        }
    }
}

@MainActor
enum MyMoviesPresentationMapper {
    static func map(
        _ states: [ViewerMovieState]
    ) -> [MyMoviesItemPresentation] {
        states.map { state in
            let status = MovieCardStatus(MovieFeedbackPresentationMapper.map(state: state))
            return MyMoviesItemPresentation(
                id: state.movieID,
                title: state.displayMetadata.title,
                releaseYear: state.displayMetadata.releaseYear.map(String.init),
                posterURL: posterURL(for: state.displayMetadata.posterPath),
                status: status,
                filters: filters(for: state),
                hasPickOneProvenance: state.watchState.isWatched && state.pickOneProvenance != nil
            )
        }
    }

    private static func filters(for state: ViewerMovieState) -> Set<MyMoviesFilter> {
        var filters: Set<MyMoviesFilter> = [.all]
        if state.reaction != nil { filters.insert(.rated) }
        if state.watchState.isWatched { filters.insert(.watched) }
        if state.isNotInterested { filters.insert(.notInterested) }
        return filters
    }

    private static func posterURL(for path: String?) -> URL? {
        guard let path else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w342\(path)")
    }
}
