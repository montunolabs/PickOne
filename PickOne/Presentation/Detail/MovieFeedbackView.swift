import SwiftUI

@MainActor
struct MovieFeedbackSection: View {
    let state: MovieFeedbackViewState
    let retry: () -> Void
    let setReaction: (MovieReaction) -> Void
    let removeReaction: () -> Void
    let toggleWatched: () -> Void
    let toggleNotInterested: () -> Void
    let toggleWatchlist: () -> Void

    var body: some View {
        CardSection(title: "Have you seen it?") {
            switch state {
                case .loading:
                    ProgressView("Loading your feedback...")
                        .controlSize(.small)
                        .accessibilityIdentifier("movie-feedback-loading")
                case let .failure(message):
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Retry", action: retry)
                        .accessibilityIdentifier("movie-feedback-retry")
                case let .loaded(model, isSaving, canSubmit):
                    MovieFeedbackControls(
                        model: model,
                        isSaving: isSaving,
                        canSubmit: canSubmit,
                        setReaction: setReaction,
                        removeReaction: removeReaction,
                        toggleWatched: toggleWatched,
                        toggleNotInterested: toggleNotInterested,
                        toggleWatchlist: toggleWatchlist
                    )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Movie feedback")
        .accessibilityIdentifier("movie-feedback-section")
    }
}

@MainActor
private struct MovieFeedbackControls: View {
    let model: MovieFeedbackPresentationModel
    let isSaving: Bool
    let canSubmit: Bool
    let setReaction: (MovieReaction) -> Void
    let removeReaction: () -> Void
    let toggleWatched: () -> Void
    let toggleNotInterested: () -> Void
    let toggleWatchlist: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MovieReactionPicker(
                selected: model.reaction,
                identifierPrefix: "movie-feedback-reaction",
                select: { reaction in
                    reaction == model.reaction ? removeReaction() : setReaction(reaction)
                }
            )
            // The tile names the state. VoiceOver and Voice Control also get
            // the action, because the same tile sets and clears it.
            FeedbackTileGrid(columns: 3) {
                FeedbackTile(
                    title: String(localized: "Watchlist"),
                    systemImage: "bookmark",
                    isSelected: model.isInWatchlist,
                    action: toggleWatchlist
                )
                .accessibilityLabel(model.isInWatchlist ? "Remove from Watchlist" : "Add to Watchlist")
                .accessibilityInputLabels([Text("Watchlist")])
                .accessibilityIdentifier("movie-feedback-watchlist")
                .disabled(model.isWatched)

                FeedbackTile(
                    title: String(localized: "Watched"),
                    systemImage: "eye",
                    isSelected: model.isWatched,
                    action: toggleWatched
                )
                .accessibilityLabel(model.isWatched ? "Mark unwatched" : "Mark watched")
                .accessibilityInputLabels([Text("Watched")])
                .accessibilityIdentifier("movie-feedback-watched")

                FeedbackTile(
                    title: String(localized: "Not interested"),
                    systemImage: "nosign",
                    isSelected: model.isNotInterested,
                    action: toggleNotInterested
                )
                .accessibilityLabel(model.isNotInterested ? "Undo Not interested" : "Not interested")
                .accessibilityInputLabels([Text("Not interested")])
                .accessibilityIdentifier("movie-feedback-not-interested")
                .disabled(model.isWatched)
            }

            if !isSaving, !canSubmit {
                Text("Feedback controls are unavailable until movie details can be loaded.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .disabled(isSaving || !canSubmit)
    }
}
