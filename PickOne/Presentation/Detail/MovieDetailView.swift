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
    @State private var isPlayingTrailer = false
    @State private var failedTrailer: MovieTrailer?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
                    // The player stays still above the page: nothing may cover it.
                    VStack(spacing: 0) {
                        if isPlayingTrailer, let trailer = data.trailer { player(trailer) }
                        ScrollView { content(data) }
                    }
                    .ignoresSafeArea(edges: isPlayingTrailer ? [] : .top)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbar {
            if isPlayingTrailer {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close trailer", systemImage: "xmark") {
                        setPlayingTrailer(false)
                    }
                }
            }
        }
        .task {
            await model.load()
        }
        .onDisappear {
            isPlayingTrailer = false
            handoffTask?.cancel()
            handoffTask = nil
            feedbackTask?.cancel()
            feedbackTask = nil
        }
        .alert(
            "Couldn't play the trailer",
            isPresented: Binding { failedTrailer != nil } set: { if !$0 { failedTrailer = nil } },
            presenting: failedTrailer
        ) { trailer in
            Button("Open in YouTube") {
                if let url = URL(string: "https://www.youtube.com/watch?v=\(trailer.youTubeID)") { openURL(url) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .feedbackFailureAlert(model: model, isActive: !isRating)
        .sheet(isPresented: $isRating) {
            MovieFeedbackSheet(model: model, imagePipeline: imagePipeline, perform: rate)
        }
    }

    private func player(_ trailer: MovieTrailer) -> some View {
        TrailerPlayer(
            trailer: trailer,
            didEnd: { setPlayingTrailer(false) },
            didFail: {
                failedTrailer = trailer
                setPlayingTrailer(false)
            }
        )
        .aspectRatio(16 / 9, contentMode: .fit)
        // On its side, the iPhone gives the player the whole height.
        .frame(maxWidth: .infinity)
        .layoutPriority(1)
        .transition(.opacity)
    }

    private func setPlayingTrailer(_ isPlaying: Bool) {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.45)) { isPlayingTrailer = isPlaying }
    }

    private func content(_ data: MovieDetailPresentationModel) -> some View {
        VStack(spacing: 16) {
            MovieDetailHeader(
                data: data,
                imagePipeline: imagePipeline,
                isPlayingTrailer: isPlayingTrailer,
                playTrailer: { setPlayingTrailer(true) }
            )
            VStack(spacing: ScreenStyle.cardSpacing) {
                MovieAvailabilityView(
                    state: model.availabilityState,
                    title: data.title,
                    imagePipeline: imagePipeline,
                    openPlaybackOptions: openPlaybackOptions
                )
                .padding(.bottom, 4)
                feedback
                if let otherCountries = model.otherCountries {
                    OtherCountriesRow(data: otherCountries)
                }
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
            rate: {
                // The panel would cover the player.
                setPlayingTrailer(false)
                isRating = true
            }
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
    private static let shortLineLimit = 4
    let text: String
    @State private var isExpanded = false
    @State private var shortHeight: CGFloat = 0
    @State private var fullHeight: CGFloat = 0

    var body: some View {
        CardSection(title: "Synopsis") {
            if text.isEmpty {
                Text("No synopsis available.")
                    .foregroundStyle(.secondary)
            } else {
                Text(verbatim: text)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : Self.shortLineLimit)
                    .background {
                        measure(lineLimit: Self.shortLineLimit) { shortHeight = $0 }
                        measure(lineLimit: nil) { fullHeight = $0 }
                    }
                // A synopsis that is already complete has nothing more to read.
                if fullHeight > shortHeight + 1 {
                    Button(isExpanded ? "Show less" : "Read more") {
                        isExpanded.toggle()
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("synopsis-read-more")
                }
            }
        }
    }

    private func measure(lineLimit: Int?, height: @escaping (CGFloat) -> Void) -> some View {
        Text(verbatim: text)
            .lineLimit(lineLimit)
            .fixedSize(horizontal: false, vertical: true)
            .hidden()
            .onGeometryChange(for: CGFloat.self, of: \.size.height, action: height)
    }
}
