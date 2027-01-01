import Foundation

protocol DecisionCandidateClient: Sendable {
    func discoverPage(
        _ page: Int,
        context: DecisionCandidateContext
    ) async throws -> DecisionCandidatePageDTO

    func discover(
        _ query: DecisionCandidateQuery,
        context: DecisionCandidateContext
    ) async throws -> DecisionCandidatePageDTO
}

final class TMDBDecisionCandidateClient {
    private let httpClient: any HTTPClient
    private let apiKey: String
    private let contentLocale: MovieContentLocale

    init(httpClient: any HTTPClient, apiKey: String, contentLocale: MovieContentLocale) {
        self.httpClient = httpClient
        self.apiKey = apiKey
        self.contentLocale = contentLocale
    }
}

extension TMDBDecisionCandidateClient: DecisionCandidateClient {
    func discoverPage(
        _ page: Int,
        context: DecisionCandidateContext
    ) async throws -> DecisionCandidatePageDTO {
        try await readablePage(page, filters: [:], context: context)
    }

    func discover(
        _ query: DecisionCandidateQuery,
        context: DecisionCandidateContext
    ) async throws -> DecisionCandidatePageDTO {
        switch query {
            case let .popular(genreID):
                try await readablePage(
                    1,
                    filters: ["with_genres": String(genreID)],
                    context: context
                )
            case let .topRated(genreID):
                try await readablePage(
                    1,
                    filters: [
                        "with_genres": String(genreID),
                        "sort_by": "vote_average.desc",
                        // Without a minimum, one perfect vote comes first.
                        "vote_count.gte": "50",
                    ],
                    context: context
                )
            case .bestRated:
                try await readablePage(
                    1,
                    filters: ["sort_by": "vote_average.desc", "vote_count.gte": "50"],
                    context: context
                )
            case let .themed(keywordIDs, page):
                try await readablePage(
                    page,
                    filters: ["with_keywords": keywordIDs.map(String.init).joined(separator: "|")],
                    context: context
                )
        }
    }

    private func readablePage(
        _ page: Int,
        filters: [String: String],
        context: DecisionCandidateContext
    ) async throws -> DecisionCandidatePageDTO {
        let language = contentLocale.rawValue
        var response = try await requestPage(page, filters: filters, context: context, language: language)
        response.results = try await ReadableTitle.resolve(response.results, language: language) {
            try await requestPage(page, filters: filters, context: context, language: $0).results
        }
        return response
    }

    private func requestPage(
        _ page: Int,
        filters: [String: String],
        context: DecisionCandidateContext,
        language: String
    ) async throws -> DecisionCandidatePageDTO {
        try await httpClient.request(
            endpoint: "discover/movie",
            method: .get,
            parameters: parameters(page: page, context: context, language: language)
                .merging(filters) { _, filter in filter },
            headers: ["Authorization": "Bearer \(apiKey)"],
            timeout: nil,
            body: nil
        )
    }

    private func parameters(
        page: Int,
        context: DecisionCandidateContext,
        language: String
    ) -> [String: String] {
        var parameters = [
            "include_adult": "false",
            "include_video": "false",
            "language": language,
            "page": String(page),
            // No `region`: it does not change which movies are returned, but
            // it makes TMDB report the regional release date, so Home showed a
            // different year than Movie Detail. `watch_region` scopes
            // availability.
            "sort_by": "popularity.desc",
            "watch_region": context.region.code,
            "with_watch_monetization_types": "flatrate|free|ads",
            "with_watch_providers": context.selectedProviderIDs
                .map(String.init)
                .joined(separator: "|"),
        ]
        if let cutoff = context.releaseCutoff {
            parameters["primary_release_date.gte"] = String(
                format: "%04d-%02d-%02d", cutoff.year, cutoff.month, cutoff.day
            )
        }
        if let mood = context.mood {
            parameters.merge(moodParameters(mood)) { _, mood in mood }
        }
        return parameters
    }

    /// TMDB reads `|` as any of the genres and `,` as all of them. Excluded
    /// genres are joined with `,`, which leaves out a movie with any of them.
    private func moodParameters(_ mood: TonightMood) -> [String: String] {
        var parameters = ["with_runtime.gte": String(TonightMood.minimumRuntime)]
        if !mood.requestedGenreIDs.isEmpty {
            parameters["with_genres"] = mood.requestedGenreIDs.map(String.init).joined(separator: "|")
        }
        if !mood.excludedGenreIDs.isEmpty {
            parameters["without_genres"] = mood.excludedGenreIDs.map(String.init).joined(separator: ",")
        }
        if let runtime = mood.runtimeRange {
            parameters["with_runtime.lte"] = String(runtime.upperBound)
        }
        return parameters
    }
}
