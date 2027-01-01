import SwiftUI

/// Says where the movie is included and offers to open it there.
@MainActor
struct MovieAvailabilityView: View {
    @Environment(\.openURL) private var openURL
    let state: MovieAvailabilityViewState
    let title: String
    let imagePipeline: ImagePipeline
    let openPlaybackOptions: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            switch state {
                case .loading:
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .accessibilityLabel("Loading availability")
                case let .eligible(data):
                    let destinations = data.destinations(title: title)
                    watchButton(data, destinations: destinations)
                    // The button already names the services it can open.
                    if destinations.count < data.providers.count {
                        Text("Included with \(names(data.providers))")
                            .font(.subheadline.weight(.semibold))
                    }
                    caption(MovieAvailabilityViewState.attribution)
                case let .free(data):
                    Text(freeMessage(data.providers))
                        .font(.subheadline.weight(.semibold))
                    watchButton(data, destinations: data.destinations(title: title))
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
    private func watchButton(
        _ data: WatchableAvailabilityPresentationModel,
        destinations: [WatchDestination]
    ) -> some View {
        if destinations.count == 1, let destination = destinations.first {
            Button {
                openURL(destination.link)
            } label: {
                label("Watch on \(destination.provider.name)")
            }
            .primaryAction()
            .accessibilityHint(destination.link.hint(service: destination.provider.name, title: title))
            .accessibilityIdentifier("detail-watch-\(destination.id)")
        } else if !destinations.isEmpty {
            Menu {
                ForEach(destinations) { destination in
                    Button {
                        openURL(destination.link)
                    } label: {
                        Text("Watch on \(destination.provider.name)")
                    }
                    .accessibilityHint(destination.link.hint(service: destination.provider.name, title: title))
                }
            } label: {
                HStack(spacing: 10) {
                    Text("Watch on")
                        .font(.headline)
                    HomeProviderLogos(
                        providers: destinations.map {
                            HomeDecisionProviderItem(
                                id: $0.id, name: $0.provider.name, logoURL: $0.provider.logoURL
                            )
                        },
                        imagePipeline: imagePipeline
                    )
                    .fixedSize()
                }
                .frame(maxWidth: .infinity)
            }
            .primaryAction()
            .accessibilityLabel(Text("Watch on \(names(destinations.map(\.provider)))"))
            .accessibilityIdentifier("detail-watch-menu")
        } else if data.showsPlaybackOptionsAction {
            Button(action: openPlaybackOptions) {
                label("Open TMDB")
            }
            .primaryAction()
            .accessibilityHint(Text(verbatim: MovieAvailabilityViewState.handoffTitle))
            .accessibilityIdentifier("detail-watch-tmdb")
        }
    }

    /// Some countries have many free services, so only the first ones are named.
    private func freeMessage(_ providers: [AvailabilityProviderPresentationModel]) -> LocalizedStringKey {
        let limit = 3
        guard providers.count > limit else { return "Free on \(names(providers))" }
        let first = providers.prefix(limit).map(\.name).joined(separator: ", ")
        return "Free on \(first) and \(providers.count - limit) more"
    }

    private func names(_ providers: [AvailabilityProviderPresentationModel]) -> String {
        providers.map(\.name).formatted(.list(type: .and))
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
