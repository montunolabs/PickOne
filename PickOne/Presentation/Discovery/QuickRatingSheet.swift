import SwiftUI

/// Rates a movie from its poster in Discover.
@MainActor
struct QuickRatingSheet: View {
    @Environment(\.dismiss) private var dismiss
    let movie: DiscoveryMovieItem
    let model: MovieMarksModel
    let imagePipeline: ImagePipeline
    let viewerStateDidChange: @MainActor (DecisionViewerStateChange) -> Void
    @State private var failed = false

    private var mark: MovieFeedbackPresentationModel? {
        model.marks[movie.id]
    }

    var body: some View {
        FittedSheet {
            VStack(alignment: .leading, spacing: 14) {
                MovieSheetHeader(
                    title: movie.title,
                    detail: movie.releaseYearText,
                    posterURL: movie.posterURL,
                    imagePipeline: imagePipeline,
                    close: { dismiss() }
                )
                MovieReactionPicker(
                    selected: mark?.reaction,
                    identifierPrefix: "quick-rating",
                    select: { reaction in
                        submit(mark?.reaction == reaction ? .removeReaction : .assignReaction(reaction))
                    }
                )
                FeedbackTileGrid(columns: 2) {
                    let isSaved = mark?.isInWatchlist == true
                    FeedbackTile(
                        title: isSaved
                            ? String(localized: "Remove from Watchlist")
                            : String(localized: "Add to Watchlist"),
                        systemImage: "bookmark",
                        isSelected: isSaved,
                        action: { submit(isSaved ? .removeFromWatchlist : .saveToWatchlist) }
                    )
                    .accessibilityIdentifier("quick-rating-watchlist")
                    let isRejected = mark?.isNotInterested == true
                    FeedbackTile(
                        title: String(localized: "Not interested"),
                        systemImage: "nosign",
                        isSelected: isRejected,
                        action: { submit(isRejected ? .removeNotInterested : .setNotInterested) }
                    )
                    .accessibilityIdentifier("quick-rating-not-interested")
                }
                .disabled(mark?.isWatched == true)
                if failed {
                    Text("Your feedback wasn't saved. Please try again.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .disabled(model.isSaving)
        }
        .interactiveDismissDisabled(model.isSaving)
    }

    private func submit(_ action: ViewerMovieStateTransition.Action) {
        guard let metadata = movie.feedbackMetadata else {
            failed = true
            return
        }
        Task {
            do {
                if let change = try await model.apply(action, movieID: movie.id, metadata: metadata) {
                    viewerStateDidChange(change)
                }
                dismiss()
            } catch {
                failed = true
            }
        }
    }
}
