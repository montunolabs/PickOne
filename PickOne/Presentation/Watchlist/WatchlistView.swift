//
//  WatchlistView.swift
//  PickOne
//
//  View for displaying and managing the user's watchlist
//

import SwiftUI

@MainActor
struct WatchlistView: View {
    @State private var path: [WatchlistRoute] = []
    let model: WatchlistViewModel
    let getMovieDetail: GetMovieDetailUseCase
    let getViewerMovieState: GetViewerMovieStateUseCase
    let updateViewerMovieState: UpdateViewerMovieStateUseCase
    let checkAvailability: CheckMovieAvailabilityUseCase
    let preparePlaybackOptions: PreparePlaybackOptionsUseCase
    let imagePipeline: ImagePipeline
    let openDiscover: () -> Void
    var viewerStateDidChange: @MainActor (DecisionViewerStateChange) -> Void = { _ in }
    var eligibilityDidChange: @MainActor (DecisionEligibilityChange) -> Void = { _ in }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                switch model.state {
                    case .idle:
                        MovieCardPlaceholders(label: "Loading your movies...")

                    case .empty:
                        emptyView

                    case let .loaded(data):
                        watchlistContent(data: data)
                }
            }
            .screenTitle("Watchlist")
            .navigationDestination(for: WatchlistRoute.self) { route in
                movieDetail(movieID: route.movieID)
            }
            .task {
                await model.load()
            }
            .alert(
                "Watchlist update failed",
                isPresented: Binding(
                    get: { model.actionErrorMessage != nil },
                    set: { if !$0 { model.actionErrorMessage = nil } }
                )
            ) {
                Button("OK") {
                    model.actionErrorMessage = nil
                }
            } message: {
                Text(model.actionErrorMessage ?? "Please try again.")
            }
        }
    }

    // MARK: - Subviews

    private var emptyView: some View {
        EmptyStateView(
            title: String(localized: "Your watchlist is empty"),
            message: String(localized: "Save what you want to watch here. Home will take it into account."),
            systemImage: "bookmark",
            actionTitle: "Go to Discover",
            action: openDiscover
        )
    }

    private func watchlistContent(data: WatchlistPresentationModel) -> some View {
        List {
            Text("Home always considers these movies.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .plainCardRow()
            ForEach(data.items) { item in
                // A button instead of a link, which would add its own arrow.
                Button {
                    path.append(WatchlistRoute(movieID: item.id))
                } label: {
                    MovieCardRow(
                        title: item.title,
                        detail: MovieDisplayText.facts(item.releaseYear, item.rating),
                        posterURL: item.posterURL,
                        status: nil,
                        imagePipeline: imagePipeline
                    ) {
                        Text(verbatim: item.addedDate)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .plainCardRow()
                .accessibilityIdentifier("watchlist-row-\(item.id)")
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        Task { await model.remove(movieId: item.id) }
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private func movieDetail(movieID: Int) -> some View {
        let dependencies = MovieDetailNavigationDependencies(
            getMovieDetail: getMovieDetail,
            getViewerMovieState: getViewerMovieState,
            updateViewerMovieState: updateViewerMovieState,
            checkAvailability: checkAvailability,
            preparePlaybackOptions: preparePlaybackOptions,
            viewerStateDidChange: viewerStateDidChange,
            eligibilityDidChange: eligibilityDidChange
        ).refreshingProjection {
            await model.load()
        }
        return MovieDetailDestination(
            movieID: movieID,
            imagePipeline: imagePipeline,
            navigationDependencies: dependencies
        )
    }
}

private extension View {
    func plainCardRow() -> some View {
        listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(
                top: ScreenStyle.cardSpacing / 2,
                leading: ScreenStyle.margin,
                bottom: ScreenStyle.cardSpacing / 2,
                trailing: ScreenStyle.margin
            ))
    }
}

private struct WatchlistRoute: Hashable {
    let movieID: Int
}
