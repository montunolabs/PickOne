import SwiftUI

@MainActor
struct HomeDecisionView: View {
    @Environment(\.locale) private var locale
    let model: HomeDecisionViewModel
    var confirmationModel: ViewingConfirmationViewModel?
    let getMovieDetail: GetMovieDetailUseCase
    let getViewerMovieState: GetViewerMovieStateUseCase
    let updateViewerMovieState: UpdateViewerMovieStateUseCase
    let checkAvailability: CheckMovieAvailabilityUseCase
    let preparePlaybackOptions: PreparePlaybackOptionsUseCase
    let imagePipeline: ImagePipeline
    let reviewMyMovies: () -> Void
    let reviewStreamingServices: () -> Void

    @State private var navigationPath: [HomeDecisionRoute] = []
    @State private var isHomeVisible = false

    var body: some View {
        NavigationStack(path: $navigationPath) {
            Group {
                HomeDecisionContent(
                    state: model.state,
                    mood: model.mood,
                    pickModel: model.pickModel,
                    exhaustion: model.exhaustion,
                    updateFeedback: model.updateFeedback,
                    replacementMovieIDs: model.replacementMovieIDs,
                    isFindingMore: model.isFindingMore,
                    imagePipeline: imagePipeline,
                    updateViewerMovieState: updateViewerMovieState,
                    viewerStateDidChange: model.reconcile,
                    refresh: model.refresh,
                    retry: model.load,
                    reviewMyMovies: reviewMyMovies,
                    reviewStreamingServices: reviewStreamingServices
                )
            }
            .task(id: model.pickModel?.activeDecision?.id) { await confirmationModel?.refresh() }
            .sheet(isPresented: asksForConfirmation) {
                if let confirmationModel {
                    ViewingConfirmationSheet(model: confirmationModel, imagePipeline: imagePipeline)
                }
            }
            .onAppear {
                isHomeVisible = true
                model.setContentLocale(locale)
                model.homeDidAppear()
                model.pickModel?.showHome()
            }
            .onDisappear {
                isHomeVisible = false
                model.homeDidDisappear()
            }
            .onChange(of: locale.identifier) {
                model.setContentLocale(locale)
                model.pickModel?.dismissPickFeedback()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Tonight")
            .toolbarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HomeMoodTitle(mood: model.mood, select: model.select)
                }
                .sharedBackgroundVisibility(.hidden)
                if showsRefresh {
                    ToolbarItem(placement: .topBarTrailing) { refreshButton }
                }
            }
            .navigationDestination(for: HomeDecisionRoute.self) { route in
                movieDetail(movieID: route.movieID)
            }
        }
        .onChange(of: navigationPath) { oldPath, newPath in
            if let route = newPath.last { model.pickModel?.showRelatedDetail(movieID: route.movieID) }
            guard !oldPath.isEmpty, newPath.isEmpty else { return }
            model.load()
        }
    }

    /// My movies shares the same questions, so Home only asks while on screen.
    private var asksForConfirmation: Binding<Bool> {
        Binding(
            get: { isHomeVisible && navigationPath.isEmpty && confirmationModel?.prompt != nil },
            set: { if !$0 { confirmationModel?.dismissPrompt() } }
        )
    }

    /// An empty or exhausted Home explains itself and offers its own actions.
    private var showsRefresh: Bool {
        guard case .loaded = model.state else { return false }
        return model.exhaustion == nil
    }

    private var isRefreshing: Bool {
        guard case let .loaded(_, isRefreshing, _) = model.state else { return false }
        return isRefreshing
    }

    private var refreshButton: some View {
        Button(action: model.refresh) {
            // A toolbar reduces a Label to its icon. The words must stay visible.
            HStack(spacing: 6) {
                Image(systemName: "arrow.clockwise")
                    .accessibilityHidden(true)
                Text("Three more")
            }
            .font(.subheadline.weight(.semibold))
        }
        .disabled(isRefreshing)
        .accessibilityHint(Text("Give me three more"))
        .accessibilityIdentifier("home-refresh")
    }

    private func movieDetail(movieID: Int) -> some View {
        let dependencies = MovieDetailNavigationDependencies(
            getMovieDetail: getMovieDetail,
            getViewerMovieState: getViewerMovieState,
            updateViewerMovieState: updateViewerMovieState,
            checkAvailability: checkAvailability,
            preparePlaybackOptions: preparePlaybackOptions,
            viewerStateDidChange: model.reconcile,
            eligibilityDidChange: model.repair
        )
        return MovieDetailDestination(
            movieID: movieID,
            imagePipeline: imagePipeline,
            navigationDependencies: dependencies
        )
    }
}

@MainActor
private struct HomeDecisionContent: View {
    let state: HomeDecisionViewState
    let mood: TonightMood?
    let pickModel: HomePickViewModel?
    let exhaustion: HomeDecisionExhaustionPresentation?
    let updateFeedback: String?
    let replacementMovieIDs: Set<Int>
    let isFindingMore: Bool
    let imagePipeline: ImagePipeline
    let updateViewerMovieState: any UpdateViewerMovieStateUseCase
    let viewerStateDidChange: @MainActor (DecisionViewerStateChange) -> Void
    let refresh: () -> Void
    let retry: () -> Void
    let reviewMyMovies: () -> Void
    let reviewStreamingServices: () -> Void

    var body: some View {
        content
    }

    @ViewBuilder
    private var content: some View {
        switch state {
            case .idle, .loading:
                ProgressView("Finding tonight's picks...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .loaded(set, isRefreshing, refreshError):
                HomeDecisionLoadedView(
                    set: set,
                    pickModel: pickModel,
                    updateFeedback: updateFeedback,
                    replacementMovieIDs: replacementMovieIDs,
                    isFindingMore: isFindingMore,
                    isRefreshing: isRefreshing,
                    refreshError: refreshError,
                    exhaustion: exhaustion,
                    imagePipeline: imagePipeline,
                    updateViewerMovieState: updateViewerMovieState,
                    viewerStateDidChange: viewerStateDidChange,
                    refresh: refresh,
                    reviewMyMovies: reviewMyMovies,
                    reviewStreamingServices: reviewStreamingServices
                )
            case let .empty(isRefreshing, refreshError):
                HomeDecisionEmptyView(
                    mood: mood,
                    isRefreshing: isRefreshing,
                    refreshError: refreshError,
                    exhaustion: exhaustion,
                    refresh: refresh,
                    reviewMyMovies: reviewMyMovies,
                    reviewStreamingServices: reviewStreamingServices
                )
            case let .failure(message):
                EmptyStateView(
                    title: String(localized: "Couldn't load tonight's picks"),
                    message: message,
                    actionTitle: "Retry",
                    action: retry
                )
        }
    }
}

@MainActor
private struct HomeDecisionLoadedView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.homeAccessibilityReductionForUITests) private var testAccessibilityReduction
    @AccessibilityFocusState private var focusedPlace: Int?
    @State private var focusAnchorPlace: Int?
    @ScaledMetric(relativeTo: .body) private var minimumRowHeight = 208.0
    @State private var noticeHeight: CGFloat = 0

    let set: HomeDecisionSetPresentationModel
    let pickModel: HomePickViewModel?
    let updateFeedback: String?
    let replacementMovieIDs: Set<Int>
    let isFindingMore: Bool
    let isRefreshing: Bool
    let refreshError: String?
    let exhaustion: HomeDecisionExhaustionPresentation?
    let imagePipeline: ImagePipeline
    let updateViewerMovieState: any UpdateViewerMovieStateUseCase
    let viewerStateDidChange: @MainActor (DecisionViewerStateChange) -> Void
    let refresh: () -> Void
    let reviewMyMovies: () -> Void
    let reviewStreamingServices: () -> Void

    var body: some View {
        GeometryReader { geometry in
            let columnWidth = columnWidth(in: geometry)
            let layout = columnWidth == nil
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: HomeDecisionLayout.rowSpacing))
                : AnyLayout(HStackLayout(alignment: .top, spacing: HomeDecisionLayout.rowSpacing))
            ScrollView {
                VStack(alignment: .leading, spacing: HomeDecisionLayout.rowSpacing) {
                    if let notice = set.notice {
                        Text(notice)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .onGeometryChange(for: CGFloat.self, of: \.size.height) { noticeHeight = $0 }
                            .accessibilityIdentifier("home-mood-notice")
                    }
                    if let exhaustion {
                        HomeDecisionExhaustionControls(
                            exhaustion: exhaustion,
                            isRefreshing: isRefreshing,
                            refresh: refresh,
                            reviewMyMovies: reviewMyMovies,
                            reviewStreamingServices: reviewStreamingServices
                        )
                    } else if let refreshError {
                        Label(refreshError, systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    // At most three eager cards. Each place keeps its size, so a
                    // replacement fades in without moving the others.
                    layout {
                        ForEach(Array(set.items.enumerated()), id: \.offset) { place, item in
                            ZStack { card(for: item, at: place, isColumn: columnWidth != nil) }
                                .frame(width: columnWidth, height: cardHeight(in: geometry, columnWidth: columnWidth))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, HomeDecisionLayout.verticalPadding)
                .animation(
                    HomeDecisionTransition.animation(reduceMotion: reduceMotion || testAccessibilityReduction),
                    value: set.items.map(\.id)
                )
            }
            .scrollBounceBehavior(.always)
        }
        .onChange(of: updateFeedback) { _, feedback in
            if let feedback { AccessibilityNotification.Announcement(feedback).post() }
        }
        .onChange(of: pickModel?.pickFeedback) { _, feedback in
            if let feedback { AccessibilityNotification.Announcement(feedback.announcement).post() }
        }
        .onChange(of: set.items.map(\.id)) { oldIDs, newIDs in
            guard oldIDs != newIDs, let place = focusAnchorPlace else { return }
            focusedPlace = nil
            Task { @MainActor in
                await Task.yield()
                focusedPlace = place
            }
        }
        .onChange(of: focusedPlace) { _, newPlace in
            if let newPlace { focusAnchorPlace = newPlace }
        }
    }

    private var horizontalPadding: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? 16 : 20
    }

    private func availableSize(in geometry: GeometryProxy) -> CGSize {
        let notice = set.notice == nil ? 0 : noticeHeight + HomeDecisionLayout.rowSpacing
        return CGSize(
            width: geometry.size.width - horizontalPadding * 2,
            height: geometry.size.height - notice
        )
    }

    /// Nil where the movies are rows.
    private func columnWidth(in geometry: GeometryProxy) -> CGFloat? {
        let size = availableSize(in: geometry)
        guard !dynamicTypeSize.isAccessibilitySize,
              HomeDecisionLayout.showsColumns(availableSize: size, minimumRowHeight: minimumRowHeight)
        else { return nil }
        return HomeDecisionLayout.columnWidth(availableWidth: size.width)
    }

    private func cardHeight(in geometry: GeometryProxy, columnWidth: CGFloat?) -> CGFloat? {
        guard !dynamicTypeSize.isAccessibilitySize else { return nil }
        let height = availableSize(in: geometry).height
        guard let columnWidth else {
            return HomeDecisionLayout.rowHeight(availableHeight: height, minimum: minimumRowHeight)
        }
        return HomeDecisionLayout.columnHeight(
            availableHeight: height, columnWidth: columnWidth, detailsHeight: minimumRowHeight
        )
    }

    private func card(for item: HomeDecisionMovieItem, at place: Int, isColumn: Bool) -> some View {
        HomeDecisionCard(
            item: item,
            isNew: replacementMovieIDs.contains(item.id),
            isRefreshing: isRefreshing,
            isFindingMore: isFindingMore,
            columnDetailsHeight: isColumn ? minimumRowHeight : nil,
            pickModel: pickModel,
            imagePipeline: imagePipeline,
            updateViewerMovieState: updateViewerMovieState,
            viewerStateDidChange: viewerStateDidChange,
            feedbackDidCommit: {
                focusAnchorPlace = place
                focusedPlace = place
            }
        )
        .id(item.id)
        .transition(.opacity)
        .accessibilityElement(children: .contain)
        .accessibilityFocused($focusedPlace, equals: place)
        .accessibilityIdentifier(focusAnchorPlace == place
            ? "home-focus-target-place-\(place)" : "home-place-\(place)")
    }
}

@MainActor
private struct HomeDecisionEmptyView: View {
    let mood: TonightMood?
    let isRefreshing: Bool
    let refreshError: String?
    let exhaustion: HomeDecisionExhaustionPresentation?
    let refresh: () -> Void
    let reviewMyMovies: () -> Void
    let reviewStreamingServices: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            if let mood {
                if isRefreshing {
                    ProgressView("Finding tonight's picks...")
                } else {
                    // The title has the button that goes back to any movie.
                    ContentUnavailableView(
                        mood.emptyTitle,
                        systemImage: mood.symbolName,
                        description: Text(mood.emptyMessage)
                    )
                }
            } else if let exhaustion {
                ContentUnavailableView(
                    "No picks available right now",
                    systemImage: "film.stack",
                    description: Text(
                        """
                        We've checked more movies and revisited older suggestions, but \
                        couldn't find an unseen match we can confidently recommend from your services.
                        """
                    )
                )
                HomeDecisionExhaustionControls(
                    exhaustion: exhaustion,
                    isRefreshing: isRefreshing,
                    refresh: refresh,
                    reviewMyMovies: reviewMyMovies,
                    reviewStreamingServices: reviewStreamingServices
                )
            } else {
                ContentUnavailableView(
                    "No picks available tonight",
                    systemImage: "film.stack",
                    description: Text(
                        "No unseen movie currently meets every taste and availability rule."
                    )
                )
                HomeDecisionRefreshControls(
                    isRefreshing: isRefreshing,
                    refreshError: refreshError,
                    refresh: refresh
                )
            }
        }
        .padding(.horizontal)
    }
}

@MainActor
private struct HomeDecisionExhaustionControls: View {
    let exhaustion: HomeDecisionExhaustionPresentation
    let isRefreshing: Bool
    let refresh: () -> Void
    let reviewMyMovies: () -> Void
    let reviewStreamingServices: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if exhaustion.recommendationCount == 3 {
                Text("No more picks available right now")
                    .font(.headline)
                Text(
                    """
                    We couldn't find a different unseen match we can confidently recommend \
                    from your services. Your current picks are still available.
                    """
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            } else if exhaustion.recommendationCount > 0 {
                Text(
                    "We found only \(exhaustion.recommendationCount) strong matches right now."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            if exhaustion.canRefresh {
                Button("Give me three more", action: refresh)
                    .buttonStyle(.borderedProminent)
                    .disabled(isRefreshing)
            }
            if exhaustion.canRefresh {
                Button("Review My movies", action: reviewMyMovies)
                    .buttonStyle(.bordered)
            } else {
                Button("Review My movies", action: reviewMyMovies)
                    .buttonStyle(.borderedProminent)
            }
            Button("Review streaming services", action: reviewStreamingServices)
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
    }
}

@MainActor
private struct HomeDecisionRefreshControls: View {
    let isRefreshing: Bool
    let refreshError: String?
    let refresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let refreshError {
                Label(refreshError, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Button(action: refresh) {
                HStack {
                    if isRefreshing {
                        ProgressView()
                            .controlSize(.small)
                            .accessibilityHidden(true)
                    }
                    Text(isRefreshing ? "Finding more..." : "Give me three more")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isRefreshing)
        }
        .frame(maxWidth: .infinity)
    }
}

struct HomeDecisionRoute: Hashable {
    let movieID: Int
}
