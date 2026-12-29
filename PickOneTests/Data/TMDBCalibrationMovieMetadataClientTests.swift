import Foundation
@testable import PickOne
import Testing

@Suite("TMDB calibration metadata client tests")
struct TMDBCalibrationMovieMetadataClientTests {
    private let transport = MockHTTPTransport()

    @Test("calibration metadata uses the app language")
    func calibrationUsesSpanishLocalization() async throws {
        let httpClient = makeHTTPClient()
        let sut = TMDBCalibrationMovieMetadataClient(
            httpClient: httpClient,
            apiKey: "test-token",
            contentLocale: .spanish
        )

        let response = try await sut.getMovieDetail(id: 278)

        #expect(response.id == 278)
        let request = try #require(transport.capturedRequests.first)
        #expect(request.url?.path == "/3/movie/278")
        #expect(queryValue(named: "language", in: request) == "es-ES")
        #expect(
            request.value(forHTTPHeaderField: "Authorization")
                == "Bearer test-token"
        )
    }

    @Test("the shared movie catalog keeps its previous English localization")
    func sharedCatalogKeepsEnglishLocalization() async throws {
        let httpClient = makeHTTPClient()
        let sut = TMDBMovieCatalogClient(
            httpClient: httpClient,
            apiKey: "test-token"
        )

        _ = try await sut.getMovieDetail(id: 278)

        let request = try #require(transport.capturedRequests.first)
        #expect(queryValue(named: "language", in: request) == "en-US")
    }

    @Test("display metadata requests the selected language without changing the shared default")
    func selectedDisplayLanguage() async throws {
        let httpClient = makeHTTPClient()
        let sut = TMDBMovieCatalogClient(httpClient: httpClient, apiKey: "test-token")

        _ = try await sut.getMovieDetail(id: 278, contentLocale: .spanish)

        let request = try #require(transport.capturedRequests.first)
        #expect(queryValue(named: "language", in: request) == "es-ES")
    }

    @Test("search requests titles in the selected language")
    func searchUsesSelectedLanguage() async throws {
        let httpClient = makeHTTPClient()
        transport.setSuccessResponse(
            data: Data(#"{"page":1,"results":[],"total_pages":0,"total_results":0}"#.utf8)
        )
        let sut = TMDBMovieCatalogClient(httpClient: httpClient, apiKey: "test-token")

        _ = try await sut.searchMovies(query: "Origen", page: 1, contentLocale: .spanish)

        let request = try #require(transport.capturedRequests.first)
        #expect(request.url?.path == "/3/search/movie")
        #expect(queryValue(named: "language", in: request) == "es-ES")
    }

    private func makeHTTPClient() -> URLSessionHTTPClient {
        transport.setSuccessResponse(data: TestData.movieDetailResponseJSON)
        return URLSessionHTTPClient(
            baseURL: "https://api.themoviedb.org/3",
            session: transport.createMockSession()
        )
    }

    private func queryValue(
        named name: String,
        in request: URLRequest
    ) -> String? {
        guard let url = request.url else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first { $0.name == name }?
            .value
    }
}
