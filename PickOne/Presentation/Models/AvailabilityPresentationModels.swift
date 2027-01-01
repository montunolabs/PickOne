import Foundation

struct AvailabilityProviderPresentationModel: Identifiable, Equatable {
    let id: Int
    let name: String
    let logoURL: URL?
}

struct WatchableAvailabilityPresentationModel: Equatable {
    let providers: [AvailabilityProviderPresentationModel]
    let region: ViewingRegion
    let showsPlaybackOptionsAction: Bool

    /// The services PickOne can open for this movie.
    func destinations(title: String) -> [WatchDestination] {
        providers.compactMap { provider in
            StreamingServiceLink(providerID: provider.id, title: title, region: region)
                .map { WatchDestination(provider: provider, link: $0) }
        }
    }
}

struct WatchDestination: Identifiable, Equatable {
    let provider: AvailabilityProviderPresentationModel
    let link: StreamingServiceLink

    var id: Int {
        provider.id
    }
}

enum MovieAvailabilityViewState: Equatable {
    case loading
    case eligible(WatchableAvailabilityPresentationModel)
    /// Not in a selected service, but free in these ones.
    case free(WatchableAvailabilityPresentationModel)
    case ineligible
    case unknown

    static let title = String(localized: "Available on")
    static let ineligibleMessage = String(localized: "Not shown as included with your services.")
    static let unknownMessage = String(localized: "We couldn't verify availability.")
    static let attribution = String(localized: "Availability data from JustWatch · may change")
    static let handoffTitle = String(localized: "View playback options on TMDB")
}
