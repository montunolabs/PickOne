import Foundation

/// Opens a movie in a streaming service.
struct StreamingServiceLink: Equatable {
    let url: URL
    /// The service's home page, for services whose search only exists in their
    /// app: without the app, `url` leads to a "page not found".
    var websiteURL: URL?

    var searchesOnTheWeb: Bool {
        websiteURL == nil
    }
}

extension StreamingServiceLink {
    private static let primeVideoUnitedStatesID = 9
    private static let filminIDs = [63, 64]
    private static let movistarPlusIDs = [2241, 149]
    private static let appleTVID = 350
    private static let mubiID = 11

    /// None of the services documents a way to open a specific movie from a
    /// title, so PickOne opens the service's own search for the title. `nil` when
    /// PickOne does not know the service's search.
    init?(providerID: Int, title: String, region: ViewingRegion) {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }

        let url: URL?
        switch providerID {
            case StreamingService.netflix.providerID:
                url = Self.search("https://www.netflix.com/search", "q", title)
            case StreamingService.amazonPrimeVideo.providerID, Self.primeVideoUnitedStatesID:
                url = Self.search("https://www.primevideo.com/search", "phrase", title)
            case StreamingService.disneyPlus.providerID:
                url = Self.search("https://www.disneyplus.com/browse/search", "q", title)
                websiteURL = URL(string: "https://www.disneyplus.com/")
            case StreamingService.hboMax.providerID:
                url = Self.search("https://play.hbomax.com/search", "q", title)
                websiteURL = URL(string: "https://www.hbomax.com/")
            case Self.appleTVID:
                let country = region.code.lowercased()
                url = Self.search("https://tv.apple.com/\(country)/search", "term", title)
            case Self.mubiID:
                url = Self.search("https://mubi.com/search/films", "query", title)
            case _ where Self.movistarPlusIDs.contains(providerID):
                url = Self.search("https://www.movistarplus.es/buscador", "q", title)
            case _ where Self.filminIDs.contains(providerID):
                // Filmin answers "not found" when the title in the path has a slash.
                let title = title.replacing("/", with: " ")
                url = URL(string: "https://www.filmin.es/busqueda/texto")
                    .flatMap { Self.search($0.appending(path: title).absoluteString, "q", title) }
            default:
                url = nil
        }
        guard let url else { return nil }
        self.url = url
    }

    private static func search(_ address: String, _ queryName: String, _ title: String) -> URL? {
        var components = URLComponents(string: address)
        components?.queryItems = [URLQueryItem(name: queryName, value: title)]
        return components?.url
    }
}
