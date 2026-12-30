import Foundation

protocol MovieKeywordClient: Sendable {
    func getKeywords(movieID: Int) async throws -> MovieKeywordsDTO
}

struct TMDBMovieKeywordClient: MovieKeywordClient {
    let httpClient: any HTTPClient
    let apiKey: String

    func getKeywords(movieID: Int) async throws -> MovieKeywordsDTO {
        try await httpClient.request(
            endpoint: "movie/\(movieID)/keywords",
            method: .get,
            parameters: [:],
            headers: ["Authorization": "Bearer \(apiKey)"],
            timeout: nil,
            body: nil
        )
    }
}
