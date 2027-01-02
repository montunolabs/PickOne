import Foundation

protocol MovieCatalogClient: Sendable {
    func getTopRated(page: Int, contentLocale: MovieContentLocale) async throws -> MovieListResponseDTO
    func getMovieDetail(id: Int) async throws -> MovieDetailDTO
    func getMovieDetail(id: Int, contentLocale: MovieContentLocale) async throws -> MovieDetailDTO
    func getSimilarMovies(
        id: Int,
        page: Int,
        contentLocale: MovieContentLocale
    ) async throws -> MovieListResponseDTO
    func searchMovies(
        query: String,
        page: Int,
        contentLocale: MovieContentLocale
    ) async throws -> SearchResponseDTO
    func getMovieCredits(id: Int) async throws -> CreditsResponseDTO
}

final class TMDBMovieCatalogClient {
    private enum Endpoint {
        case topRated
        case movieDetail(id: Int)
        case similarMovies(id: Int)
        case search
        case credits(id: Int)

        var path: String {
            switch self {
                case .topRated:
                    "movie/top_rated"
                case let .movieDetail(id):
                    "movie/\(id)"
                case let .similarMovies(id):
                    // "movie/{id}/similar" returns mostly unrelated titles.
                    "movie/\(id)/recommendations"
                case .search:
                    "search/movie"
                case let .credits(id):
                    "movie/\(id)/credits"
            }
        }
    }

    private let httpClient: HTTPClient
    private let apiKey: String
    private let language: String

    init(httpClient: HTTPClient, apiKey: String, language: String = "en-US") {
        self.httpClient = httpClient
        self.apiKey = apiKey
        self.language = language
    }
}

extension TMDBMovieCatalogClient: MovieCatalogClient {
    func getTopRated(page: Int, contentLocale: MovieContentLocale) async throws -> MovieListResponseDTO {
        var response = try await requestTopRated(page: page, language: contentLocale.rawValue)
        response.results = try await ReadableTitle.resolve(
            response.results,
            language: contentLocale.rawValue
        ) { try await requestTopRated(page: page, language: $0).results }
        return response
    }

    private func requestTopRated(page: Int, language: String) async throws -> MovieListResponseDTO {
        try await httpClient.request(
            endpoint: Endpoint.topRated.path,
            method: .get,
            parameters: buildParameters(page: page, language: language),
            headers: authHeaders,
            timeout: nil,
            body: nil
        )
    }

    func getMovieDetail(id: Int) async throws -> MovieDetailDTO {
        try await requestMovieDetail(id: id, language: language)
    }

    func getMovieDetail(id: Int, contentLocale: MovieContentLocale) async throws -> MovieDetailDTO {
        let movie = try await requestMovieDetail(id: id, language: contentLocale.rawValue)
        let resolved = try await ReadableTitle.resolve(
            [movie],
            language: contentLocale.rawValue
        ) { try await [requestMovieDetail(id: id, language: $0)] }
        return resolved.first ?? movie
    }

    private func requestMovieDetail(id: Int, language: String) async throws -> MovieDetailDTO {
        // The trailers come in the same answer, in the movie's language or English.
        var parameters = buildParameters(language: language)
        parameters["append_to_response"] = "videos"
        parameters["include_video_language"] = "\(language.prefix(2)),en"
        return try await httpClient.request(
            endpoint: Endpoint.movieDetail(id: id).path,
            method: .get,
            parameters: parameters,
            headers: authHeaders,
            timeout: nil,
            body: nil
        )
    }

    func getSimilarMovies(
        id: Int,
        page: Int,
        contentLocale: MovieContentLocale
    ) async throws -> MovieListResponseDTO {
        var response = try await requestSimilar(id: id, page: page, language: contentLocale.rawValue)
        response.results = try await ReadableTitle.resolve(
            response.results,
            language: contentLocale.rawValue
        ) { try await requestSimilar(id: id, page: page, language: $0).results }
        return response
    }

    private func requestSimilar(id: Int, page: Int, language: String) async throws -> MovieListResponseDTO {
        try await httpClient.request(
            endpoint: Endpoint.similarMovies(id: id).path,
            method: .get,
            parameters: buildParameters(page: page, language: language),
            headers: authHeaders,
            timeout: nil,
            body: nil
        )
    }

    func searchMovies(
        query: String,
        page: Int,
        contentLocale: MovieContentLocale
    ) async throws -> SearchResponseDTO {
        var response = try await requestSearch(
            query: query, page: page, language: contentLocale.rawValue
        )
        response.results = try await ReadableTitle.resolve(
            response.results,
            language: contentLocale.rawValue
        ) { try await requestSearch(query: query, page: page, language: $0).results }
        return response
    }

    private func requestSearch(
        query: String,
        page: Int,
        language: String
    ) async throws -> SearchResponseDTO {
        try await httpClient.request(
            endpoint: Endpoint.search.path,
            method: .get,
            parameters: buildParameters(
                query: query,
                page: page,
                language: language
            ),
            headers: authHeaders,
            timeout: nil,
            body: nil
        )
    }

    func getMovieCredits(id: Int) async throws -> CreditsResponseDTO {
        try await httpClient.request(
            endpoint: Endpoint.credits(id: id).path,
            method: .get,
            parameters: buildParameters(),
            headers: authHeaders,
            timeout: nil,
            body: nil
        )
    }

    private var authHeaders: [String: String] {
        ["Authorization": "Bearer \(apiKey)"]
    }

    private func buildParameters(
        query: String? = nil,
        page: Int? = nil,
        language: String? = nil
    ) -> [String: String] {
        var params: [String: String] = [:]

        params["language"] = language ?? self.language

        if let query {
            params["query"] = query
        }

        if let page {
            params["page"] = "\(page)"
        }

        return params
    }
}
