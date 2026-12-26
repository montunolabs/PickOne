import Foundation

protocol DecisionCandidateClient: Sendable {
    func discoverPage(
        _ page: Int,
        context: DecisionCandidateContext
    ) async throws -> DecisionCandidatePageDTO
}

final class TMDBDecisionCandidateClient {
    private let httpClient: any HTTPClient
    private let apiKey: String

    init(httpClient: any HTTPClient, apiKey: String) {
        self.httpClient = httpClient
        self.apiKey = apiKey
    }
}

extension TMDBDecisionCandidateClient: DecisionCandidateClient {
    func discoverPage(
        _ page: Int,
        context: DecisionCandidateContext
    ) async throws -> DecisionCandidatePageDTO {
        try await httpClient.request(
            endpoint: "discover/movie",
            method: .get,
            parameters: parameters(page: page, context: context),
            headers: ["Authorization": "Bearer \(apiKey)"],
            timeout: nil,
            body: nil
        )
    }

    private func parameters(
        page: Int,
        context: DecisionCandidateContext
    ) -> [String: String] {
        var parameters = [
            "include_adult": "false",
            "include_video": "false",
            "language": "es-ES",
            "page": String(page),
            // No `region`: it does not change which movies are returned, but
            // it makes TMDB report the regional release date, so Home showed a
            // different year than Movie Detail. `watch_region` scopes
            // availability.
            "sort_by": "popularity.desc",
            "watch_region": context.region.code,
            "with_watch_monetization_types": "flatrate",
            "with_watch_providers": context.selectedProviderIDs
                .map(String.init)
                .joined(separator: "|"),
        ]
        if let cutoff = context.releaseCutoff {
            parameters["primary_release_date.gte"] = String(
                format: "%04d-%02d-%02d", cutoff.year, cutoff.month, cutoff.day
            )
        }
        return parameters
    }
}
