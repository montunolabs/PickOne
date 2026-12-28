//
//  WatchlistPresentationModels.swift
//  PickOne
//
//  Presentation models for the Watchlist screen
//

import Foundation

// MARK: - Presentation Model

struct WatchlistPresentationModel: Equatable {
    let items: [WatchlistItemPresentation]

    var isEmpty: Bool {
        items.isEmpty
    }

    static let empty = WatchlistPresentationModel(items: [])
}

struct WatchlistItemPresentation: Identifiable, Equatable {
    let id: Int
    let title: String
    let posterURL: URL?
    let releaseYear: String?
    let rating: String?
    let addedDate: String

    /// The MovieSummary for passing to use cases
    let movieSummary: MovieSummary
}

// MARK: - Mapper

@MainActor
enum WatchlistPresentationMapper {
    static func map(snapshot: WatchlistSnapshot) -> WatchlistPresentationModel {
        let sorted = snapshot.toWatch.sorted { $0.addedAt > $1.addedAt }

        return WatchlistPresentationModel(
            items: sorted.map(mapItem)
        )
    }

    private static func mapItem(_ item: WatchlistItem) -> WatchlistItemPresentation {
        WatchlistItemPresentation(
            id: item.id,
            title: item.movie.title,
            posterURL: posterURL(for: item.movie.posterPath),
            releaseYear: item.movie.releaseYear.map(String.init),
            rating: MovieDisplayText.rating(item.movie.rating),
            addedDate: MovieDisplayText.added(item.addedAt),
            movieSummary: item.movie
        )
    }

    private static func posterURL(for path: String?) -> URL? {
        guard let path else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w342\(path)")
    }
}
