//
//  SearchView.swift
//  PickOne
//
//  View for searching movies
//

import SwiftUI

@MainActor
struct SearchView: View {
    let model: SearchViewModel
    let marksModel: MovieMarksModel
    let getMovieDetail: GetMovieDetailUseCase
    let getViewerMovieState: GetViewerMovieStateUseCase
    let updateViewerMovieState: UpdateViewerMovieStateUseCase
    let checkAvailability: CheckMovieAvailabilityUseCase
    let preparePlaybackOptions: PreparePlaybackOptionsUseCase
    let imagePipeline: ImagePipeline
    var viewerStateDidChange: @MainActor (DecisionViewerStateChange) -> Void = { _ in }
    var eligibilityDidChange: @MainActor (DecisionEligibilityChange) -> Void = { _ in }

    var body: some View {
        NavigationStack {
            Group {
                switch model.state {
                    case let .idle(history):
                        historyView(history: history)

                    case .searching:
                        MovieCardPlaceholders(label: "Searching...")

                    case let .results(data):
                        resultsView(data: data)

                    case let .empty(query):
                        EmptyStateView(
                            title: String(localized: "No results"),
                            message: String(localized: "No movies found for \"\(query)\""),
                            systemImage: "magnifyingglass",
                            actionTitle: "Clear",
                            action: { model.clearSearch() }
                        )

                    case let .error(message):
                        EmptyStateView(
                            title: String(localized: "Search failed"),
                            message: message,
                            systemImage: "wifi.slash",
                            actionTitle: "Try again",
                            action: { model.selectHistoryItem(model.query) }
                        )
                }
            }
            .screenTitle("Search")
            .navigationDestination(for: SearchRoute.self) { route in
                movieDetail(movieID: route.movieID)
            }
            .searchable(
                text: Binding(
                    get: { model.query },
                    set: { model.onQueryChange($0) }
                ),
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text("Movie title")
            )
            .task { await marksModel.load() }
            .onAppear {
                model.handleAppear()
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private func historyView(history: [String]) -> some View {
        if history.isEmpty {
            EmptyStateView(
                title: String(localized: "Search for movies"),
                message: String(localized: "Find a movie by title"),
                systemImage: "magnifyingglass",
                actionTitle: nil,
                action: nil
            )
        } else {
            List {
                Section {
                    ForEach(history, id: \.self) { query in
                        Button {
                            model.selectHistoryItem(query)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "clock")
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                                Text(query)
                                    .foregroundStyle(Color.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    HStack {
                        Text("Recent Searches")
                        Spacer()
                        Button("Clear") {
                            model.clearHistory()
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private func resultsView(data: SearchPresentationModel) -> some View {
        ScrollView {
            LazyVStack(spacing: ScreenStyle.cardSpacing) {
                ForEach(data.items) { item in
                    NavigationLink(value: SearchRoute(movieID: item.id)) {
                        MovieCardRow(
                            title: item.title,
                            detail: MovieDisplayText.facts(item.releaseYear, item.rating),
                            posterURL: item.posterURL,
                            status: MovieCardStatus(marksModel.marks[item.id]),
                            imagePipeline: imagePipeline
                        )
                    }
                    .buttonStyle(.plain)
                    .task {
                        if item.id == data.items.last?.id {
                            await model.loadNextPage()
                        }
                    }
                }
                if data.isLoadingNextPage {
                    ProgressView().padding()
                }
            }
            .padding(.horizontal, ScreenStyle.margin)
            .padding(.vertical, 8)
        }
        .scrollDismissesKeyboard(.immediately)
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
        )
        return MovieDetailDestination(
            movieID: movieID,
            imagePipeline: imagePipeline,
            navigationDependencies: dependencies
        )
    }
}

private struct SearchRoute: Hashable {
    let movieID: Int
}
