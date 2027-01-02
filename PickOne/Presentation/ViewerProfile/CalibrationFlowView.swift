import SwiftUI

enum CalibrationLayout {
    static let posterSpacing: CGFloat = 24
    /// Four ratings in a row stay as readable as on a narrow upright screen.
    private static let minimumQuestionsWidth: CGFloat = 330

    /// Above the questions, the poster would have no height left.
    static func isSideBySide(_ size: CGSize) -> Bool {
        size.width > size.height
    }

    static func posterSize(in size: CGSize) -> CGSize {
        let remaining = size.width - posterSpacing - minimumQuestionsWidth
        let width = max(0, min(size.height * 2 / 3, size.width * 0.4, remaining))
        return CGSize(width: width, height: width * 3 / 2)
    }
}

@MainActor
struct CalibrationFlowView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Bindable var model: ViewerProfileViewModel
    let mode: CalibrationPresentationMode
    let imagePipeline: ImagePipeline
    @State private var confirmsCancelCalibration = false

    var body: some View {
        Group {
            if model.isResolvingCalibrationCatalog {
                CalibrationCatalogLoadingView()
            } else {
                calibrationContent
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(mode == .firstOnboarding ? "Taste calibration" : "Repeat calibration")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if mode == .recalibration {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        model.dismissRecalibration()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel", role: .destructive) {
                        confirmsCancelCalibration = true
                    }
                    .accessibilityLabel("Cancel calibration")
                    .confirmationDialog(
                        "Cancel this calibration?",
                        isPresented: $confirmsCancelCalibration,
                        titleVisibility: .visible
                    ) {
                        Button("Cancel calibration", role: .destructive) {
                            Task { await model.resetDraft() }
                        }
                        Button("Keep calibration", role: .cancel) {}
                    } message: {
                        Text("Your current saved preferences will stay unchanged.")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var calibrationContent: some View {
        switch model.currentDestination(for: mode) {
            case .movie:
                movieCard
            case .lowSignalDecision:
                lowSignalDecision
            case .completion:
                completionRetry
            case nil:
                ProgressView()
        }
    }

    @ViewBuilder
    private var movieCard: some View {
        if dynamicTypeSize.isAccessibilitySize {
            ScrollView {
                movieContent { poster.frame(height: 300) }
            }
        } else {
            GeometryReader { geometry in
                if CalibrationLayout.isSideBySide(geometry.size) {
                    sideBySideContent
                } else {
                    movieContent { poster.frame(maxHeight: .infinity) }
                }
            }
        }
    }

    private var sideBySideContent: some View {
        GeometryReader { geometry in
            let posterSize = CalibrationLayout.posterSize(in: geometry.size)
            HStack(spacing: CalibrationLayout.posterSpacing) {
                poster.frame(width: posterSize.width, height: posterSize.height)
                ViewThatFits(in: .vertical) {
                    questions(spacing: 14)
                    questions(spacing: 8)
                    questions(spacing: 6, isCompact: true)
                    ScrollView { questions(spacing: 6, isCompact: true) }
                }
                .frame(maxWidth: 480)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, ScreenStyle.margin)
        .padding(.vertical, 4)
    }

    private func questions(spacing: CGFloat, isCompact: Bool = false) -> some View {
        VStack(spacing: spacing) {
            explanation(isCompact: isCompact)
            progress
            movieTitle
            reactionButtons
            backButton
        }
    }

    private func movieContent(@ViewBuilder poster: () -> some View) -> some View {
        VStack(spacing: 14) {
            explanation()
            progress
            poster()
            movieTitle
            reactionButtons
            backButton
        }
        .padding(.horizontal, ScreenStyle.margin)
        .padding(.top, 8)
    }

    @ViewBuilder
    private func explanation(isCompact: Bool = false) -> some View {
        if mode == .firstOnboarding {
            let text = String(
                localized: "Rate \(CalibrationFlow.confidenceTarget) movies you've seen and we'll know what to recommend."
            )
            // The text has a line break that a low screen has no room for.
            Text(verbatim: isCompact ? text.replacing("\n", with: " ") : text)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var movieTitle: some View {
        if let movie = model.currentMovie {
            VStack(spacing: 4) {
                Text(verbatim: movie.primaryText)
                    .font(.system(.title2, design: .serif, weight: .semibold))
                if let secondary = movie.secondaryText {
                    Text(verbatim: secondary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center)
        }
    }

    private var backButton: some View {
        Button("Back") {
            Task { await model.goBack(mode: mode) }
        }
        .frame(minHeight: 44)
        .disabled(model.isSaving)
    }

    /// Counts the movies the viewer has rated, because the ones they have not
    /// seen do not bring the end closer.
    private var progress: some View {
        let target = CalibrationFlow.confidenceTarget
        let rated = min(model.ratedMovieCount(for: mode), target)
        return VStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(0 ..< target, id: \.self) { index in
                    Capsule()
                        .fill(index < rated ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.tertiarySystemFill)))
                        .frame(height: 5)
                }
            }
            .accessibilityHidden(true)
            Text("\(rated) of \(target) movies rated")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var poster: some View {
        if let movie = model.currentMovie {
            Color(.tertiarySystemFill)
                .aspectRatio(2 / 3, contentMode: .fit)
                .overlay {
                    RemoteImageView(
                        url: movie.posterURL,
                        loader: imagePipeline,
                        contentMode: .fill,
                        accessibilityLabel: movie.fallbackTitle
                    )
                    .id(movie.id)
                }
                .clipShape(.rect(cornerRadius: ScreenStyle.cardRadius))
        }
    }

    private var reactionButtons: some View {
        VStack(spacing: 8) {
            reactionTiles(CalibrationReaction.allCases.filter(\.isInformativeSignal), columns: 4)
            reactionTiles(CalibrationReaction.allCases.filter { !$0.isInformativeSignal }, columns: 2)
        }
        .disabled(model.isSaving)
    }

    private func reactionTiles(_ reactions: [CalibrationReaction], columns: Int) -> some View {
        FeedbackTileGrid(columns: columns) {
            ForEach(reactions, id: \.rawValue) { reaction in
                FeedbackTile(
                    title: reaction.title,
                    systemImage: reaction.symbolName,
                    isSelected: selectedReaction == reaction,
                    action: { Task { await model.react(reaction, mode: mode) } }
                )
            }
        }
    }

    private var selectedReaction: CalibrationReaction? {
        model.pendingReaction ?? model.reactionForCurrentMovie(mode: mode)
    }

    private var lowSignalDecision: some View {
        EmptyStateView(
            title: ViewerProfileCopy.lowSignalTitle,
            message: ViewerProfileCopy.lowSignalBody,
            systemImage: "sparkles",
            actionTitle: "Rate more movies",
            action: { Task { await model.acceptOptionalExtension(mode: mode) } },
            secondaryAction: .init(title: "Start now") {
                Task {
                    if mode == .firstOnboarding {
                        await model.continueWithLowSignals()
                    } else {
                        await model.complete(mode: mode)
                    }
                }
            }
        )
        .disabled(model.isSaving)
    }

    @ViewBuilder
    private var completionRetry: some View {
        if model.hasPendingCompletionRetry {
            Button("Try again") {
                Task { await model.retryLastAction() }
            }
            .primaryAction()
            .disabled(model.isSaving)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
        }
    }
}

private extension CalibrationReaction {
    var symbolName: String {
        switch self {
            case .loveIt: "heart"
            case .likeIt: "hand.thumbsup"
            case .itWasOkay: "face.smiling"
            case .didNotLikeIt: "hand.thumbsdown"
            case .haveNotSeenIt: "eye.slash"
            case .doNotKnowIt: "questionmark.circle"
        }
    }
}
