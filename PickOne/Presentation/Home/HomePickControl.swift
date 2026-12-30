import SwiftUI

@MainActor
struct HomePickControl: View {
    let model: HomePickViewModel
    let movieID: Int
    let title: String
    let hasCurrentLocaleTitle: Bool

    private var isPicked: Bool {
        model.activeDecision?.recommendation.movieID == movieID
    }

    private var isSaving: Bool {
        model.savingMovieIDs.contains(movieID)
    }

    var body: some View {
        Button {
            if isPicked {
                model.cancel()
            } else {
                model.pick(movieID: movieID, title: title, hasCurrentLocaleTitle: hasCurrentLocaleTitle)
            }
        } label: {
            // Progress covers the label so saving never resizes the control.
            Group {
                if isPicked {
                    Image(systemName: "xmark")
                } else {
                    Text("Pick")
                        .fixedSize()
                }
            }
            .opacity(isSaving ? 0 : 1)
            .overlay {
                if isSaving {
                    ProgressView()
                        .controlSize(.small)
                }
            }
        }
        .buttonStyle(HomeCardButtonStyle(isIcon: isPicked))
        .disabled(isSaving || model.awaitingSafeSetMovieIDs.contains(movieID))
        .accessibilityLabel(isSaving
            ? (isPicked ? Text("Saving cancellation of \(title)") : savingPickLabel)
            : (isPicked ? Text("Picked: \(title)") : Text("Pick \(title)")))
        .accessibilityHint(isPicked
            ? Text("Cancels this choice without changing watched status.")
            : Text("Records your choice without marking the movie watched."))
        .accessibilityIdentifier("home-pick-\(movieID)")
        .onAppear { rememberVisibleTitle() }
        .onChange(of: title) { rememberVisibleTitle() }
        .onChange(of: hasCurrentLocaleTitle) { rememberVisibleTitle() }
        .onChange(of: isPicked) { rememberVisibleTitle() }
    }

    private var savingPickLabel: Text {
        if let replacedTitle = model.activePickTitle {
            Text("Saving \(title) as your choice instead of \(replacedTitle)")
        } else {
            Text("Saving your choice of \(title)")
        }
    }

    private func rememberVisibleTitle() {
        model.rememberVisibleTitle(
            title, movieID: movieID, hasCurrentLocaleTitle: hasCurrentLocaleTitle
        )
    }
}

@MainActor
struct HomePickRetryButton: View {
    let model: HomePickViewModel
    let movieID: Int
    let title: String
    let isPicked: Bool

    var body: some View {
        Button {
            model.retry(movieID: movieID)
        } label: {
            Text("Try again")
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .buttonStyle(HomeCardButtonStyle())
        .disabled(model.savingMovieIDs.contains(movieID) || model.awaitingSafeSetMovieIDs.contains(movieID))
        .accessibilityLabel(isPicked
            ? Text("Retry cancelling your choice of \(title)")
            : Text("Retry saving your choice of \(title)"))
        .accessibilityIdentifier("home-pick-retry-\(movieID)")
    }
}

/// Offers to open the chosen movie in a service that includes it, so the
/// decision ends in watching rather than in PickOne.
@MainActor
struct HomeWatchControl: View {
    private struct Destination: Identifiable {
        let provider: HomeDecisionProviderItem
        let link: StreamingServiceLink

        var id: Int {
            provider.id
        }
    }

    @Environment(\.openURL) private var openURL
    let item: HomeDecisionMovieItem

    private var destinations: [Destination] {
        item.providers.compactMap { provider in
            StreamingServiceLink(providerID: provider.id, title: item.title, region: item.region)
                .map { Destination(provider: provider, link: $0) }
        }
    }

    var body: some View {
        if destinations.count == 1, let destination = destinations.first {
            Button {
                openURL(destination.link)
            } label: {
                ViewThatFits(in: .horizontal) {
                    Text("Watch on \(destination.provider.name)").fixedSize()
                    Label("Watch", systemImage: "play.fill")
                }
            }
            .buttonStyle(HomeCardButtonStyle(isProminent: true))
            .accessibilityLabel(Text("Watch on \(destination.provider.name)"))
            .accessibilityHint(destination.link.hint(service: destination.provider.name, title: item.title))
            .accessibilityIdentifier("home-watch-\(destination.id)-\(item.id)")
        } else if !destinations.isEmpty {
            Menu {
                ForEach(destinations) { destination in
                    Button {
                        openURL(destination.link)
                    } label: {
                        Text("Watch on \(destination.provider.name)")
                    }
                    .accessibilityHint(destination.link.hint(service: destination.provider.name, title: item.title))
                    .accessibilityIdentifier("home-watch-\(destination.id)-\(item.id)")
                }
            } label: {
                Label("Watch", systemImage: "play.fill")
            }
            .buttonStyle(HomeCardButtonStyle(isProminent: true))
            .accessibilityIdentifier("home-watch-menu-\(item.id)")
        } else if let url = item.playbackOptionsURL {
            // PickOne has no link for these services, so the button names the
            // page it really opens.
            Button {
                openURL(url)
            } label: {
                ViewThatFits(in: .horizontal) {
                    Text("Open TMDB").fixedSize()
                    Label("Watch", systemImage: "arrow.up.right")
                }
            }
            .buttonStyle(HomeCardButtonStyle(isProminent: true))
            .accessibilityLabel(Text("View playback options on TMDB"))
            .accessibilityIdentifier("home-watch-tmdb-\(item.id)")
        }
    }
}

extension HomePickAcknowledgement {
    var announcement: String {
        switch self {
            case let .picked(title?, replacedTitle?):
                String(localized: "You picked \(title) instead of \(replacedTitle).")
            case let .picked(title?, nil):
                String(localized: "You picked \(title).")
            case .picked(nil, _):
                String(localized: "You have a Pick")
            case .cancelled:
                String(localized: "Choice cancelled.")
        }
    }
}
