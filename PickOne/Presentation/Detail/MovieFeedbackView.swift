import SwiftUI

/// Saves the movie for later or opens the panel to rate it.
@MainActor
struct MovieFeedbackActions: View {
    let state: MovieFeedbackViewState
    let retry: () -> Void
    let toggleWatchlist: () -> Void
    let rate: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            switch state {
                case .loading:
                    buttons(for: nil)
                        .disabled(true)
                case let .failure(message):
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Retry", action: retry)
                        .accessibilityIdentifier("movie-feedback-retry")
                case let .loaded(model, isSaving, canSubmit):
                    buttons(for: model)
                        .disabled(isSaving || !canSubmit)
                    if !isSaving, !canSubmit {
                        Text("Feedback controls are unavailable until movie details can be loaded.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Movie feedback")
        .accessibilityIdentifier("movie-feedback-section")
    }

    private func buttons(for model: MovieFeedbackPresentationModel?) -> some View {
        FeedbackTileGrid(columns: 2) {
            let isSaved = model?.isInWatchlist == true
            Button(action: toggleWatchlist) {
                Label("Watchlist", systemImage: "bookmark")
            }
            .buttonStyle(FeedbackCapsuleStyle(isSelected: isSaved))
            .accessibilityAddTraits(isSaved ? .isSelected : [])
            .disabled(model?.isWatched == true)
            .accessibilityLabel(isSaved ? "Remove from Watchlist" : "Add to Watchlist")
            .accessibilityInputLabels([Text("Watchlist")])
            .accessibilityIdentifier("movie-feedback-watchlist")

            let answer = model?.answer
            Button(action: rate) {
                Label {
                    Text(verbatim: answer?.title ?? String(localized: "Have you seen it?"))
                } icon: {
                    Image(systemName: answer?.symbolName ?? "eye")
                }
            }
            .buttonStyle(FeedbackCapsuleStyle(isSelected: answer != nil))
            .accessibilityHint("Opens your rating for this movie")
            .accessibilityIdentifier("movie-feedback-rate")
        }
    }
}

/// A selected button is tinted, not filled, so the watch button stays the main
/// action.
private struct FeedbackCapsuleStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .symbolVariant(isSelected ? .fill : .none)
            .font(.subheadline.weight(.semibold))
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(.tint)
            .background(
                isSelected ? AnyShapeStyle(.tint.opacity(0.18)) : AnyShapeStyle(.clear),
                in: .capsule
            )
            .background(Color(.secondarySystemGroupedBackground), in: .capsule)
            .contentShape(.capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.4)
    }
}

/// Rates a movie from its detail screen.
@MainActor
struct MovieFeedbackSheet: View {
    @Environment(\.dismiss) private var dismiss
    let model: MovieDetailViewModel
    let imagePipeline: ImagePipeline
    /// Runs an action and closes the sheet once it is saved.
    let perform: (@escaping @MainActor () async -> Void) -> Void

    var body: some View {
        FittedSheet {
            VStack(alignment: .leading, spacing: 14) {
                if case let .loaded(movie) = model.state {
                    MovieSheetHeader(
                        title: movie.title,
                        detail: String(localized: "Have you seen it?"),
                        posterURL: movie.posterURL,
                        imagePipeline: imagePipeline,
                        close: { dismiss() }
                    )
                }
                if case let .loaded(feedback, isSaving, canSubmit) = model.feedbackState {
                    controls(feedback)
                        .disabled(isSaving || !canSubmit)
                        .interactiveDismissDisabled(isSaving)
                }
            }
        }
        .feedbackFailureAlert(model: model, isActive: true)
    }

    private func controls(_ feedback: MovieFeedbackPresentationModel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            MovieReactionPicker(
                selected: feedback.reaction,
                identifierPrefix: "movie-feedback-reaction",
                select: { reaction in
                    perform {
                        if reaction == feedback.reaction {
                            await model.removeReaction()
                        } else {
                            await model.setReaction(reaction)
                        }
                    }
                }
            )
            // The tile names the state. VoiceOver and Voice Control also get
            // the action, because the same tile sets and clears it.
            FeedbackTileGrid(columns: 2) {
                FeedbackTile(
                    title: String(localized: "Watched"),
                    systemImage: "eye",
                    isSelected: feedback.isWatched,
                    action: { perform(model.toggleWatched) }
                )
                .accessibilityLabel(feedback.isWatched ? "Mark unwatched" : "Mark watched")
                .accessibilityInputLabels([Text("Watched")])
                .accessibilityIdentifier("movie-feedback-watched")

                FeedbackTile(
                    title: String(localized: "Not interested"),
                    systemImage: "nosign",
                    isSelected: feedback.isNotInterested,
                    action: { perform(model.toggleNotInterested) }
                )
                .accessibilityLabel(feedback.isNotInterested ? "Undo Not interested" : "Not interested")
                .accessibilityInputLabels([Text("Not interested")])
                .accessibilityIdentifier("movie-feedback-not-interested")
                .disabled(feedback.isWatched)
            }
        }
    }
}

extension MovieFeedbackPresentationModel {
    /// The strongest thing the viewer has said about the movie.
    var answer: (title: String, symbolName: String)? {
        if let reaction { return (reaction.title, reaction.symbolName) }
        if isWatched { return (String(localized: "Watched"), "eye") }
        if isNotInterested { return (String(localized: "Not interested"), "nosign") }
        return nil
    }
}

extension View {
    /// Only the screen on top can present the alert.
    func feedbackFailureAlert(model: MovieDetailViewModel, isActive: Bool) -> some View {
        alert(
            "Feedback update failed",
            isPresented: Binding(
                get: { isActive && model.feedbackActionErrorMessage != nil },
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
}
