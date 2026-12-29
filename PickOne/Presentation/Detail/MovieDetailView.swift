import SwiftUI

@MainActor
struct MovieDetailNavigationDependencies {
    let getMovieDetail: GetMovieDetailUseCase
    let getViewerMovieState: GetViewerMovieStateUseCase
    let updateViewerMovieState: UpdateViewerMovieStateUseCase
    let checkAvailability: CheckMovieAvailabilityUseCase
    let preparePlaybackOptions: PreparePlaybackOptionsUseCase
    let viewerStateDidChange: @MainActor (DecisionViewerStateChange) -> Void
    let eligibilityDidChange: @MainActor (DecisionEligibilityChange) -> Void

    func makeViewModel(
        movieID: Int,
        contentLocale: MovieContentLocale? = nil
    ) -> MovieDetailViewModel {
        MovieDetailViewModel(
            movieId: movieID,
            contentLocale: contentLocale,
            getMovieDetail: getMovieDetail,
            getViewerMovieState: getViewerMovieState,
            updateViewerMovieState: updateViewerMovieState,
            checkAvailability: checkAvailability,
            preparePlaybackOptions: preparePlaybackOptions,
            viewerStateDidChange: viewerStateDidChange,
            eligibilityDidChange: eligibilityDidChange
        )
    }

    func refreshingProjection(
        _ refresh: @escaping @MainActor () async -> Void
    ) -> MovieDetailNavigationDependencies {
        let upstreamViewerStateDidChange = viewerStateDidChange
        return MovieDetailNavigationDependencies(
            getMovieDetail: getMovieDetail,
            getViewerMovieState: getViewerMovieState,
            updateViewerMovieState: updateViewerMovieState,
            checkAvailability: checkAvailability,
            preparePlaybackOptions: preparePlaybackOptions,
            viewerStateDidChange: { change in
                upstreamViewerStateDidChange(change)
                Task { await refresh() }
            },
            eligibilityDidChange: eligibilityDidChange
        )
    }
}

@MainActor
struct MovieDetailView: View {
    @Environment(\.openURL) private var openURL
    @State private var handoffTask: Task<Void, Never>?
    @State private var feedbackTask: Task<Void, Never>?
    @State private var isRating = false

    let model: MovieDetailViewModel
    let imagePipeline: ImagePipeline
    let navigationDependencies: MovieDetailNavigationDependencies

    var body: some View {
        Group {
            switch model.state {
                case .idle, .loading:
                    ProgressView("Loading details...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case let .error(errorMessage):
                    EmptyStateView(
                        title: String(localized: "Couldn't load details"),
                        message: errorMessage,
                        systemImage: "wifi.slash",
                        actionTitle: "Retry",
                        action: { Task { await model.load() } }
                    )
                case let .loaded(data):
                    ScrollView { content(data) }
                        .ignoresSafeArea(edges: .top)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .task {
            await model.load()
        }
        .onDisappear {
            handoffTask?.cancel()
            handoffTask = nil
            feedbackTask?.cancel()
            feedbackTask = nil
        }
        .feedbackFailureAlert(model: model, isActive: !isRating)
        .sheet(isPresented: $isRating) {
            MovieFeedbackSheet(model: model, imagePipeline: imagePipeline, perform: rate)
        }
    }

    private func content(_ data: MovieDetailPresentationModel) -> some View {
        VStack(spacing: 16) {
            MovieDetailHeader(data: data, imagePipeline: imagePipeline)
            VStack(spacing: ScreenStyle.cardSpacing) {
                MovieAvailabilityView(
                    state: model.availabilityState,
                    title: data.title,
                    imagePipeline: imagePipeline,
                    openPlaybackOptions: openPlaybackOptions
                )
                .padding(.bottom, 4)
                feedback
                SynopsisSection(text: data.overview)
                CreditsSection(
                    directorName: data.directorName,
                    cast: data.cast,
                    isUnavailable: data.isCreditsUnavailable,
                    imagePipeline: imagePipeline
                )
                if !data.similar.isEmpty {
                    SimilarMoviesSection(
                        movies: data.similar,
                        imagePipeline: imagePipeline,
                        navigationDependencies: navigationDependencies
                    )
                }
            }
            .padding(.horizontal, ScreenStyle.margin)
        }
        .padding(.bottom, 24)
    }

    private var feedback: some View {
        MovieFeedbackActions(
            state: model.feedbackState,
            retry: { performFeedbackAction(model.retryFeedback) },
            toggleWatchlist: { performFeedbackAction(model.toggleWatchlist) },
            rate: { isRating = true }
        )
    }

    private func rate(_ action: @escaping @MainActor () async -> Void) {
        performFeedbackAction {
            await action()
            if model.feedbackActionErrorMessage == nil { isRating = false }
        }
    }

    private func openPlaybackOptions() {
        handoffTask?.cancel()
        handoffTask = Task {
            guard let url = await model.preparePlaybackOptions(), !Task.isCancelled else { return }
            openURL(url)
        }
    }

    private func performFeedbackAction(
        _ action: @escaping @MainActor () async -> Void
    ) {
        feedbackTask?.cancel()
        feedbackTask = Task {
            await action()
        }
    }
}

@MainActor
private struct SynopsisSection: View {
    let text: String
    @State private var isExpanded = false

    var body: some View {
        CardSection(title: "Synopsis") {
            if text.isEmpty {
                Text("No synopsis available.")
                    .foregroundStyle(.secondary)
            } else {
                Text(verbatim: text)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 4)
                Button(isExpanded ? "Show less" : "Read more") {
                    isExpanded.toggle()
                }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
            }
        }
    }
}
