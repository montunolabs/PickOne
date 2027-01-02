import SwiftUI

@MainActor
struct HomeDecisionCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var artwork: UIImage?
    @State private var quickFeedbackTask: Task<Void, Never>?
    @State private var quickFeedbackModel: HomeQuickFeedbackViewModel

    let item: HomeDecisionMovieItem
    let isNew: Bool
    let isRefreshing: Bool
    let isFindingMore: Bool
    /// The height of the text under the poster. Nil puts it beside the poster.
    let columnDetailsHeight: CGFloat?
    let pickModel: HomePickViewModel?
    let imagePipeline: ImagePipeline

    init(
        item: HomeDecisionMovieItem,
        isNew: Bool = false,
        isRefreshing: Bool = false,
        isFindingMore: Bool = false,
        columnDetailsHeight: CGFloat? = nil,
        pickModel: HomePickViewModel? = nil,
        imagePipeline: ImagePipeline,
        updateViewerMovieState: any UpdateViewerMovieStateUseCase,
        viewerStateDidChange: @escaping @MainActor (DecisionViewerStateChange) -> Void,
        feedbackDidCommit: @escaping @MainActor () -> Void = {}
    ) {
        self.item = item
        self.isNew = isNew
        self.isRefreshing = isRefreshing
        self.isFindingMore = isFindingMore
        self.columnDetailsHeight = columnDetailsHeight
        self.pickModel = pickModel
        self.imagePipeline = imagePipeline
        _quickFeedbackModel = State(initialValue: HomeQuickFeedbackViewModel(
            movieID: item.id,
            metadata: item.feedbackMetadata,
            updateViewerMovieState: updateViewerMovieState,
            viewerStateDidChange: { change in
                feedbackDidCommit()
                viewerStateDidChange(change)
            },
            alreadyWatchedRecorder: { pickModel?.alreadyWatchedRecorder(movieID: item.id) ?? {} }
        ))
    }

    private var isPicked: Bool {
        pickModel?.activeDecision?.recommendation.movieID == item.id
    }

    private var hasPickFailure: Bool {
        pickModel?.failedMovieIDs.contains(item.id) == true
    }

    private var isReplacing: Bool {
        isFindingMore || quickFeedbackModel.state == .submitted
    }

    var body: some View {
        content
            .accessibilityHidden(isReplacing)
            .background(Color(.secondarySystemGroupedBackground))
            .overlay {
                if isReplacing { replacementCover }
            }
            .clipShape(.rect(cornerRadius: 24))
            .overlay {
                if isPicked {
                    RoundedRectangle(cornerRadius: 24).strokeBorder(.tint, lineWidth: 2)
                }
            }
            .alert(
                "Couldn't save feedback",
                isPresented: Binding(
                    get: { quickFeedbackModel.state == .failed },
                    set: { _ in }
                )
            ) {
                Button("Try again") {
                    performQuickFeedback(quickFeedbackModel.retry)
                }
                Button("Cancel", role: .cancel) {
                    quickFeedbackModel.cancelFailure()
                }
            } message: {
                Text("Your feedback wasn't saved. Please try again.")
            }
            .onChange(of: isRefreshing) { _, isRefreshing in
                if !isRefreshing { quickFeedbackModel.updateDidFinish() }
            }
            .onDisappear {
                quickFeedbackTask?.cancel()
                quickFeedbackTask = nil
            }
            .task(id: artworkIdentity) {
                let loaded = await HomeDecisionArtworkLoader.load(
                    posterURL: item.posterURL,
                    backdropURL: item.backdropURL,
                    using: imagePipeline
                )
                guard !Task.isCancelled else { return }
                artwork = loaded
            }
    }

    @ViewBuilder
    private var content: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                poster.frame(height: 160)
                details
                    .padding(16)
            }
        } else {
            GeometryReader { geometry in
                let layout = columnDetailsHeight == nil
                    ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                layout {
                    poster.frame(
                        width: columnDetailsHeight == nil
                            ? geometry.size.height * HomeDecisionLayout.posterAspectRatio : nil,
                        height: columnDetailsHeight.map { max(0, geometry.size.height - $0) }
                    )
                    details
                        .padding(EdgeInsets(top: 14, leading: 14, bottom: 12, trailing: 12))
                }
            }
        }
    }

    private var artworkIdentity: String {
        "\(item.id)|\(item.posterURL?.absoluteString ?? "")|\(item.backdropURL?.absoluteString ?? "")"
    }

    /// Its frame never depends on the image, so loading cannot move the card.
    private var poster: some View {
        NavigationLink(value: HomeDecisionRoute(movieID: item.id)) {
            Color(.tertiarySystemFill)
                // In a column, a poster cut short loses its foot, not the faces.
                .overlay(alignment: columnDetailsHeight == nil ? .center : .top) {
                    if let artwork {
                        Image(uiImage: artwork)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "film")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                            .frame(maxHeight: .infinity)
                    }
                }
                .clipped()
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Open movie details for \(item.title)"))
        .accessibilityIdentifier("home-poster-link-\(item.id)")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 4) {
            NavigationLink(value: HomeDecisionRoute(movieID: item.id)) {
                HomeDecisionCardText(
                    item: item,
                    isNew: isNew,
                    isPicked: isPicked,
                    pickFailure: pickFailure
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home-recommendation-\(item.id)")

            actions
        }
    }

    private var pickFailure: String? {
        guard hasPickFailure else { return nil }
        return isPicked
            ? String(localized: "Your choice couldn't be cancelled. Please try again.")
            : String(localized: "Your choice couldn't be saved. Please try again.")
    }

    /// Pick keeps its position when it is used: last beside the feedback menu,
    /// first when large text stacks the actions.
    @ViewBuilder
    private var actions: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    pickControl
                    if !hasPickFailure { secondaryControl }
                    watchControl
                }
                if hasPickFailure { secondaryControl }
            }
            .padding(.top, 8)
        } else {
            HStack(spacing: 8) {
                // The controls take the space they need first.
                HomeProviderLogos(providers: item.providers, imagePipeline: imagePipeline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 8) {
                    secondaryControl
                    pickControl
                    watchControl
                }
                .layoutPriority(1)
            }
        }
    }

    @ViewBuilder
    private var secondaryControl: some View {
        if hasPickFailure, let pickModel {
            HomePickRetryButton(model: pickModel, movieID: item.id, title: item.title, isPicked: isPicked)
        } else if !isPicked {
            quickFeedbackControl
        }
    }

    @ViewBuilder
    private var pickControl: some View {
        if let pickModel {
            HomePickControl(
                model: pickModel,
                movieID: item.id,
                title: item.title,
                hasCurrentLocaleTitle: item.hasCurrentLocaleTitle
            )
        }
    }

    @ViewBuilder
    private var watchControl: some View {
        if isPicked, !hasPickFailure {
            HomeWatchControl(item: item)
        }
    }

    private var replacementCover: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(isFindingMore ? "Finding more..." : "Finding another...")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Updating recommendations for \(item.title)"))
        .accessibilityIdentifier("home-feedback-updating-\(item.id)")
    }

    @ViewBuilder
    private var quickFeedbackControl: some View {
        if quickFeedbackModel.state == .saving {
            ProgressView()
                .controlSize(.small)
                .frame(width: 44, height: 44)
                .accessibilityLabel(Text("Saving feedback for \(item.title)"))
                .accessibilityIdentifier("home-feedback-saving-\(item.id)")
        } else {
            feedbackMenu
        }
    }

    private var feedbackMenu: some View {
        Menu {
            Section("Rate") {
                quickFeedbackButton(
                    "Loved it",
                    systemImage: "heart.fill",
                    action: .assignReaction(.loveIt)
                )
                quickFeedbackButton(
                    "Liked it",
                    systemImage: "hand.thumbsup.fill",
                    action: .assignReaction(.likeIt)
                )
                quickFeedbackButton(
                    "It was okay",
                    systemImage: "hand.thumbsup",
                    action: .assignReaction(.itWasOkay)
                )
                quickFeedbackButton(
                    "Didn't like it",
                    systemImage: "hand.thumbsdown.fill",
                    action: .assignReaction(.didNotLikeIt)
                )
            }

            quickFeedbackButton(
                "Already watched",
                systemImage: "eye",
                action: .markWatched
            )
            quickFeedbackButton(
                "Not interested",
                systemImage: "hand.thumbsdown",
                action: .setNotInterested
            )
        } label: {
            Image(systemName: "ellipsis")
        }
        .buttonStyle(HomeCardButtonStyle(isIcon: true))
        .accessibilityLabel("More options for \(item.title)")
        .accessibilityIdentifier("home-feedback-menu-\(item.id)")
    }

    private func quickFeedbackButton(
        _ title: String,
        systemImage: String,
        action: ViewerMovieStateTransition.Action
    ) -> some View {
        Button {
            performQuickFeedback {
                await quickFeedbackModel.submit(action)
            }
        } label: {
            Label(LocalizedStringKey(title), systemImage: systemImage)
        }
        .accessibilityIdentifier("home-feedback-\(item.id)-\(action.accessibilityIdentifier)")
    }

    private func performQuickFeedback(
        _ action: @escaping @MainActor () async -> Void
    ) {
        quickFeedbackTask?.cancel()
        quickFeedbackTask = Task {
            await action()
        }
    }
}

@MainActor
private struct HomeDecisionCardText: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let item: HomeDecisionMovieItem
    let isNew: Bool
    let isPicked: Bool
    let pickFailure: String?

    var body: some View {
        content
            .frame(
                maxWidth: .infinity,
                maxHeight: dynamicTypeSize.isAccessibilitySize ? nil : .infinity,
                alignment: .topLeading
            )
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Open movie details")
    }

    /// The card's height is fixed, so a long title takes a smaller size before
    /// anything is shortened.
    @ViewBuilder
    private var content: some View {
        if dynamicTypeSize.isAccessibilitySize {
            text(titleStyle: .title3)
        } else {
            ViewThatFits(in: .vertical) {
                text(titleStyle: .title3)
                text(titleStyle: .headline)
                text(titleStyle: .subheadline)
                text(titleStyle: .subheadline, titleLines: 3, reasonLines: 2)
            }
        }
    }

    private func text(
        titleStyle: Font.TextStyle,
        titleLines: Int? = nil,
        reasonLines: Int? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            status
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tint)

            Text(item.title)
                .font(.system(titleStyle, design: .serif, weight: .semibold))
                .lineLimit(titleLines)
                .layoutPriority(2)

            // A failure takes the space it needs to be read in full.
            if pickFailure == nil {
                Text(dynamicTypeSize.isAccessibilitySize ? servicesAndDetails : item.details)
                    .accessibilityLabel(servicesAndDetails)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .layoutPriority(1)
            }

            Text(pickFailure ?? item.reason)
                .font(.footnote)
                .lineLimit(pickFailure == nil ? reasonLines : nil)
        }
    }

    private var status: some View {
        HStack(spacing: 6) {
            if isPicked {
                Label("Picked", systemImage: "checkmark")
                    .labelStyle(.titleAndIcon)
            } else if isNew {
                Text("New · \(item.role)")
            } else {
                Text(item.role)
            }
            if item.isSaved {
                Image(systemName: "bookmark.fill")
                    .accessibilityLabel(Text("Saved"))
            }
        }
        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
    }

    /// Logos show the services on the card, so their names are only read aloud
    /// or shown at sizes where the card grows.
    private var servicesAndDetails: String {
        [item.providers.map(\.name).formatted(), item.details]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }
}

private extension ViewerMovieStateTransition.Action {
    var accessibilityIdentifier: String {
        switch self {
            case .assignReaction(.loveIt): "love-it"
            case .assignReaction(.likeIt): "like-it"
            case .assignReaction(.itWasOkay): "it-was-okay"
            case .assignReaction(.didNotLikeIt): "did-not-like-it"
            case .markWatched: "already-watched"
            case .setNotInterested: "not-interested"
            case .confirmPick, .confirmationReaction, .removeReaction,
                 .removeNotInterested,
                 .markUnwatched,
                 .saveToWatchlist,
                 .removeFromWatchlist:
                "unsupported"
        }
    }
}
