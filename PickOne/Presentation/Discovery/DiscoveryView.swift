import SwiftUI

@MainActor
struct DiscoveryView: View {
    @ScaledMetric(relativeTo: .body) private var minimumCardWidth = 100.0

    @State private var ratedMovie: DiscoveryMovieItem?
    let model: DiscoveryViewModel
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
                    case .idle, .loading:
                        MovieCardPlaceholders(label: "Loading picks...")
                    case let .error(errorMessage):
                        EmptyStateView(
                            title: String(localized: "Couldn't load movies"),
                            message: errorMessage,
                            systemImage: "wifi.slash",
                            actionTitle: "Retry",
                            action: { Task { await model.loadInitial() } }
                        )
                    case let .loaded(data) where data.movies.isEmpty:
                        EmptyStateView(
                            title: String(localized: "No movies yet"),
                            message: String(localized: "Try again in a moment."),
                            actionTitle: "Reload",
                            action: { Task { await model.loadInitial() } }
                        )
                    case let .loaded(data):
                        grid(data)
                }
            }
            .screenTitle("Discover")
            .navigationDestination(for: DiscoveryRoute.self) { route in
                movieDetail(movieID: route.movieID)
            }
            .task { await model.loadInitial() }
            .task { await marksModel.load() }
            .sheet(item: $ratedMovie) { movie in
                QuickRatingSheet(
                    movie: movie,
                    model: marksModel,
                    imagePipeline: imagePipeline,
                    viewerStateDidChange: viewerStateDidChange
                )
            }
        }
    }

    private func grid(_ data: MovieSummaryPresentationModel) -> some View {
        ScrollView {
            Text("Rate the ones you know and your recommendations will improve.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, ScreenStyle.margin)
            LazyVGrid(columns: columns, spacing: 18) {
                ForEach(data.movies) { movie in
                    DiscoveryPoster(
                        movie: movie,
                        status: MovieCardStatus(marksModel.marks[movie.id]),
                        pipeline: imagePipeline,
                        rate: { ratedMovie = movie }
                    )
                    .task { await model.loadNextPageIfNeeded(current: movie) }
                }
            }
            .padding(.horizontal, ScreenStyle.margin)
            .padding(.vertical, 8)

            if data.isLoadingNextPage {
                ProgressView().padding()
            }
        }
    }

    private var columns: [GridItem] {
        [
            GridItem(
                .adaptive(minimum: min(minimumCardWidth, 180), maximum: 180),
                spacing: 12,
                alignment: .top
            ),
        ]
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

/// The poster opens the movie. The button on its corner rates it in place.
@MainActor
private struct DiscoveryPoster: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let movie: DiscoveryMovieItem
    let status: MovieCardStatus?
    let pipeline: ImagePipeline
    let rate: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            NavigationLink(value: DiscoveryRoute(movieID: movie.id)) {
                VStack(alignment: .leading, spacing: 8) {
                    poster
                    Text(verbatim: movie.title)
                        .font(.footnote.weight(.semibold))
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(Color.primary)
                }
                .contentShape(.rect)
                .accessibilityElement(children: .combine)
                .accessibilityHint(Text("Open movie details"))
            }
            .buttonStyle(.plain)

            // Same shape as the poster, so the button follows its corner
            // whatever the height of the title below.
            Color.clear
                .aspectRatio(2 / 3, contentMode: .fit)
                .allowsHitTesting(false)
                .overlay(alignment: .bottomTrailing) { rateButton }
        }
    }

    private var poster: some View {
        Color(.tertiarySystemFill)
            .aspectRatio(2 / 3, contentMode: .fit)
            .overlay {
                RemoteImageView(
                    url: movie.posterURL,
                    loader: pipeline,
                    contentMode: .fill,
                    accessibilityLabel: movie.title
                )
            }
            .clipShape(.rect(cornerRadius: 18))
            .accessibilityHidden(true)
    }

    private var rateButton: some View {
        Button(action: rate) {
            Image(systemName: status?.systemImage ?? "star")
                .symbolVariant(status == nil ? .none : .fill)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(
                    status == nil ? AnyShapeStyle(.black.opacity(0.65)) : AnyShapeStyle(.tint),
                    in: .circle
                )
                .frame(width: 48, height: 48)
                .contentShape(.rect)
                // The circle has a fixed size over the poster.
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Rate \(movie.title)"))
        .accessibilityValue(Text(verbatim: status?.text ?? ""))
        .accessibilityIdentifier("discover-rate-\(movie.id)")
    }
}

private struct DiscoveryRoute: Hashable {
    let movieID: Int
}
