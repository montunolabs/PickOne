import SwiftUI

/// Asks about the last picked movie over Home, without moving its cards.
@MainActor
struct ViewingConfirmationSheet: View {
    let model: ViewingConfirmationViewModel
    let imagePipeline: ImagePipeline

    var body: some View {
        FittedSheet {
            VStack(alignment: .leading, spacing: 16) {
                if let decision = model.prompt {
                    let movieID = decision.recommendation.movieID
                    MovieSheetHeader(
                        title: model.titles[movieID] ?? String(localized: "Your picked movie"),
                        detail: MovieDisplayText.picked(decision.pickedAt),
                        posterURL: model.posterURLs[movieID],
                        imagePipeline: imagePipeline,
                        close: model.dismissPrompt
                    )
                    ViewingConfirmationQuestion(
                        model: model,
                        decision: decision,
                        asksForReaction: model.satisfaction != nil
                    )
                }
                ViewingConfirmationStatus(model: model)
            }
        }
        .interactiveDismissDisabled(model.isSaving)
        .accessibilityIdentifier("viewing-confirmation")
    }
}

/// The confirmations Home stopped asking about, answered from My movies.
@MainActor
struct PendingConfirmationsView: View {
    let model: ViewingConfirmationViewModel

    private var decisions: [ViewingDecision] {
        model.satisfaction.map { [$0] } ?? model.manual
    }

    var body: some View {
        if !decisions.isEmpty || model.failure {
            VStack(alignment: .leading, spacing: 16) {
                if !decisions.isEmpty {
                    Text("Pending confirmations")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                }
                ForEach(decisions, id: \.id) { decision in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(verbatim: model.titles[decision.recommendation.movieID]
                            ?? String(localized: "Your picked movie"))
                            .foregroundStyle(.secondary)
                        ViewingConfirmationQuestion(
                            model: model,
                            decision: decision,
                            asksForReaction: model.satisfaction != nil
                        )
                    }
                }
                ViewingConfirmationStatus(model: model)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardBackground()
            .accessibilityIdentifier("pending-confirmations")
        }
    }
}

@MainActor
private struct ViewingConfirmationQuestion: View {
    let model: ViewingConfirmationViewModel
    let decision: ViewingDecision
    let asksForReaction: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(asksForReaction ? "What did you think?" : "Did you watch it?")
                .font(.system(.title2, design: .serif, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            if asksForReaction {
                MovieReactionPicker(
                    selected: nil,
                    identifierPrefix: "confirmation-reaction",
                    select: { model.react($0, to: decision) }
                )
                answer("Not now", identifier: "confirmation-not-now", action: model.skipSatisfaction)
            } else {
                Button { model.watched(decision) } label: {
                    Text("Yes, I watched it").font(.headline).frame(maxWidth: .infinity)
                }
                .primaryAction()
                .accessibilityIdentifier("confirmation-watched")
                answer("Not yet", identifier: "confirmation-not-yet") { model.postpone(decision) }
                answer("I didn't watch it after all", identifier: "confirmation-not-watched") {
                    model.notWatched(decision)
                }
            }
        }
        .disabled(model.failure || model.isSaving)
    }

    private func answer(
        _ title: LocalizedStringKey,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title).frame(maxWidth: .infinity)
        }
        .buttonStyle(HomeCardButtonStyle())
        .accessibilityIdentifier(identifier)
    }
}

@MainActor
private struct ViewingConfirmationStatus: View {
    let model: ViewingConfirmationViewModel

    var body: some View {
        if model.failure {
            Text("Couldn't save your answer. Please try again.")
                .font(.footnote)
            Button("Retry") { model.retry() }
                .disabled(model.isSaving)
                .accessibilityIdentifier("confirmation-retry")
        }
        if model.isSaving {
            ProgressView()
                .frame(maxWidth: .infinity)
                .accessibilityLabel("Saving your answer")
        }
    }
}
