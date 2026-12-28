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
        .alert(
            "Feedback update failed",
            isPresented: Binding(
                get: { model.feedbackActionErrorMessage != nil },
                set: { if !$0 { model.feedbackActionErrorMessage = nil } }
            )
        ) {
            Button("OK") {
                model.feedbackActionErrorMessage = nil
            }
        } message: {
            Text(model.feedbackActionErrorMessage ?? "Please try again.")
        }
    }

    private func content(_ data: MovieDetailPresentationModel) -> some View {
        VStack(spacing: 16) {
            MovieDetailHeader(data: data, imagePipeline: imagePipeline)
            VStack(spacing: ScreenStyle.cardSpacing) {
                MovieAvailabilityView(
                    state: model.availabilityState,
                    title: data.title,
                    openPlaybackOptions: openPlaybackOptions
                )
                .padding(.bottom, 4)
                feedback
                SynopsisSection(text: data.overview)
                CreditsSection(
                    directorName: data.directorName,
                    topCastNames: data.topCastNames,
                    isUnavailable: data.isCreditsUnavailable
                )
                if showsPlaybackOptions(for: data) {
                    Button(action: openPlaybackOptions) {
                        Label(MovieAvailabilityViewState.handoffTitle, systemImage: "arrow.up.right.square")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .cardBackground()
                            .contentShape(.rect(cornerRadius: ScreenStyle.cardRadius))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.tint)
                }
                // TMDB "similar" results were often unrelated titles;
                // the section is hidden for v1.0.
            }
            .padding(.horizontal, ScreenStyle.margin)
        }
        .padding(.bottom, 24)
    }

    private var feedback: some View {
        MovieFeedbackSection(
            state: model.feedbackState,
            retry: { performFeedbackAction(model.retryFeedback) },
            setReaction: { reaction in
                performFeedbackAction { await model.setReaction(reaction) }
            },
            removeReaction: { performFeedbackAction(model.removeReaction) },
            toggleWatched: { performFeedbackAction(model.toggleWatched) },
            toggleNotInterested: { performFeedbackAction(model.toggleNotInterested) },
            toggleWatchlist: { performFeedbackAction(model.toggleWatchlist) }
        )
    }

    /// The main button already opens TMDB when no service has a link.
    private func showsPlaybackOptions(for data: MovieDetailPresentationModel) -> Bool {
        guard case let .eligible(availability) = model.availabilityState else { return false }
        return availability.showsPlaybackOptionsAction && availability.providers.contains {
            StreamingServiceLink.searchURL(providerID: $0.id, title: data.title) != nil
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
private struct CreditsSection: View {
    let directorName: String?
    let topCastNames: [String]
    let isUnavailable: Bool

    var body: some View {
        CardSection(title: "Cast & Crew") {
            if isUnavailable || (directorName ?? "").isEmpty && topCastNames.isEmpty {
                Text("Credits are unavailable right now.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                if let directorName, !directorName.isEmpty {
                    credit("Direction", directorName)
                }
                if !topCastNames.isEmpty {
                    credit("Cast", topCastNames.joined(separator: ", "))
                }
            }
        }
    }

    private func credit(_ role: LocalizedStringKey, _ names: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(role)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(verbatim: names)
                .font(.subheadline)
        }
        .accessibilityElement(children: .combine)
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
