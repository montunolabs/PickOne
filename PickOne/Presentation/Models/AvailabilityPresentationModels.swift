import Foundation

struct AvailabilityProviderPresentationModel: Identifiable, Equatable {
    let id: Int
    let name: String
    let logoURL: URL?
}

struct EligibleAvailabilityPresentationModel: Equatable {
    let providers: [AvailabilityProviderPresentationModel]
    let showsPlaybackOptionsAction: Bool

    /// The services PickOne can open for this movie.
    func destinations(title: String) -> [WatchDestination] {
        providers.compactMap { provider in
            StreamingServiceLink.searchURL(providerID: provider.id, title: title)
                .map { WatchDestination(provider: provider, url: $0) }
        }
    }
}

struct WatchDestination: Identifiable, Equatable {
    let provider: AvailabilityProviderPresentationModel
    let url: URL

    var id: Int {
        provider.id
    }
}

enum MovieAvailabilityViewState: Equatable {
    case loading
    case eligible(EligibleAvailabilityPresentationModel)
    case ineligible
    case unknown

    static let title = String(localized: "Available on")
    static let ineligibleMessage = String(localized: "Not shown as included with your services.")
    static let unknownMessage = String(localized: "We couldn't verify availability.")
    static let attribution = String(localized: "Availability data from JustWatch · may change")
    static let handoffTitle = String(localized: "View playback options on TMDB")
}
