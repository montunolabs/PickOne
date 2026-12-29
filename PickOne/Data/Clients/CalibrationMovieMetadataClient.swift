import Foundation

protocol CalibrationMovieMetadataClient: Sendable {
    func getMovieDetail(id: Int) async throws -> MovieDetailDTO
}

final class TMDBCalibrationMovieMetadataClient: CalibrationMovieMetadataClient {
    private let httpClient: HTTPClient
    private let apiKey: String
    private let contentLocale: MovieContentLocale

    init(httpClient: HTTPClient, apiKey: String, contentLocale: MovieContentLocale) {
        self.httpClient = httpClient
        self.apiKey = apiKey
        self.contentLocale = contentLocale
    }

    func getMovieDetail(id: Int) async throws -> MovieDetailDTO {
        try await httpClient.request(
            endpoint: "movie/\(id)",
            method: .get,
            parameters: ["language": contentLocale.rawValue],
            headers: ["Authorization": "Bearer \(apiKey)"],
            timeout: nil,
            body: nil
        )
    }
}
