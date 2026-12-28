import SwiftUI

/// Says where the movie is included and offers to open it there.
@MainActor
struct MovieAvailabilityView: View {
    private struct Destination: Identifiable {
        let provider: AvailabilityProviderPresentationModel
        let url: URL

        var id: Int {
            provider.id
        }
    }

    @Environment(\.openURL) private var openURL
    let state: MovieAvailabilityViewState
    let title: String
    let openPlaybackOptions: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            switch state {
                case .loading:
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .accessibilityLabel("Loading availability")
                case let .eligible(data):
                    watchButton(data)
                    Text("Included with \(data.providers.map(\.name).formatted(.list(type: .and)))")
                        .font(.subheadline.weight(.semibold))
                    caption(MovieAvailabilityViewState.attribution)
                case .ineligible:
                    Text(MovieAvailabilityViewState.ineligibleMessage)
                        .font(.subheadline.weight(.semibold))
                    caption(MovieAvailabilityViewState.attribution)
                case .unknown:
                    caption(MovieAvailabilityViewState.unknownMessage)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movie-availability")
    }

    @ViewBuilder
    private func watchButton(_ data: EligibleAvailabilityPresentationModel) -> some View {
        let destinations = data.providers.compactMap { provider in
            StreamingServiceLink.searchURL(providerID: provider.id, title: title)
                .map { Destination(provider: provider, url: $0) }
        }
        if destinations.count == 1, let destination = destinations.first {
            Button {
                openURL(destination.url)
            } label: {
                label("Watch on \(destination.provider.name)")
            }
            .primaryAction()
            .accessibilityHint(Text("Opens \(destination.provider.name) to search for \(title)"))
            .accessibilityIdentifier("detail-watch-\(destination.id)")
        } else if !destinations.isEmpty {
            Menu {
                ForEach(destinations) { destination in
                    Button {
                        openURL(destination.url)
                    } label: {
                        Text("Watch on \(destination.provider.name)")
                    }
                    .accessibilityHint(Text("Opens \(destination.provider.name) to search for \(title)"))
                }
            } label: {
                label("Watch")
            }
            .primaryAction()
            .accessibilityIdentifier("detail-watch-menu")
        } else if data.showsPlaybackOptionsAction {
            Button(action: openPlaybackOptions) {
                label("Open TMDB")
            }
            .primaryAction()
            .accessibilityHint(Text("View playback options on TMDB"))
            .accessibilityIdentifier("detail-watch-tmdb")
        }
    }

    private func label(_ title: LocalizedStringKey) -> some View {
        Label(title, systemImage: "arrow.up.right.square")
            .font(.headline)
            .frame(maxWidth: .infinity)
    }

    private func caption(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}
