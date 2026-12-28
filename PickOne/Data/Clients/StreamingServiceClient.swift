import Foundation

/// Downloads the raw provider list of one region. Replacing TMDB with a file
/// hosted per country only needs another implementation of this protocol.
protocol StreamingServiceRemoteSource: Sendable {
    func listings(for region: ViewingRegion) async throws -> [StreamingServiceListing]
}

final class TMDBStreamingServiceClient: StreamingServiceRemoteSource {
    private static let timeout: TimeInterval = 5
    private let httpClient: HTTPClient
    private let apiKey: String

    init(httpClient: HTTPClient, apiKey: String) {
        self.httpClient = httpClient
        self.apiKey = apiKey
    }

    func listings(for region: ViewingRegion) async throws -> [StreamingServiceListing] {
        let response: WatchProviderListResponseDTO = try await httpClient.request(
            endpoint: "watch/providers/movie",
            method: .get,
            parameters: ["watch_region": region.code],
            headers: ["Authorization": "Bearer \(apiKey)"],
            timeout: Self.timeout,
            body: nil
        )
        return response.results.map {
            StreamingServiceListing(
                providerID: $0.providerId,
                name: $0.providerName,
                logoPath: $0.logoPath,
                regionalPriority: $0.displayPriorities?[region.code] ?? $0.displayPriority ?? 999
            )
        }
    }
}
