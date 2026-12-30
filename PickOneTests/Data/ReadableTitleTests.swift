import Foundation
@testable import PickOne
import Testing

@Suite("Readable titles")
struct ReadableTitleTests {
    private let transport = MockHTTPTransport()

    @Test("only letters outside the Latin alphabet make a title unreadable", arguments: [
        ("Amélie", true),
        ("[•REC]", true),
        ("1917", true),
        ("Łódź: ¿qué pasó?", true),
        ("ది ప్యారడైజ్", false),
        ("धमाल ४", false),
        ("기생충", false),
        ("ఈNఈ Repeat", false),
    ])
    func readability(title: String, expected: Bool) {
        #expect(ReadableTitle.isReadable(title) == expected)
    }

    @Test("Home candidates use the English title when there is no readable one")
    func candidates() async throws {
        respond(
            spanish: page(#"{"id":1,"title":"ది ప్యారడైజ్"},{"id":2,"title":"Origen"}"#),
            english: page(#"{"id":2,"title":"Inception"},{"id":1,"title":"The Paradise"}"#)
        )
        let context = try #require(DecisionCandidateContext(region: .spain, selectedProviderIDs: [8]))

        let response = try await TMDBDecisionCandidateClient(
            httpClient: httpClient, apiKey: "test", contentLocale: .spanish
        )
        .discoverPage(1, context: context)

        #expect(response.results.map(\.title) == ["The Paradise", "Origen"])
        #expect(languages == ["es-ES", "en-US"])
    }

    @Test("Movie Detail, Search and Discover use the English title")
    func catalog() async throws {
        let unreadable = #"{"id":1,"adult":false,"title":"ది ప్యారడైజ్"}"#
        let readable = #"{"id":1,"adult":false,"title":"The Paradise"}"#
        let sut = TMDBMovieCatalogClient(httpClient: httpClient, apiKey: "test")

        respond(spanish: unreadable, english: readable)
        #expect(try await sut.getMovieDetail(id: 1, contentLocale: .spanish).title == "The Paradise")

        respond(spanish: page(unreadable), english: page(readable))
        let search = try await sut.searchMovies(query: "paradise", page: 1, contentLocale: .spanish)
        #expect(search.results.map(\.title) == ["The Paradise"])
        let topRated = try await sut.getTopRated(page: 1, contentLocale: .spanish)
        #expect(topRated.results.map(\.title) == ["The Paradise"])
        let similar = try await sut.getSimilarMovies(id: 7, page: 1, contentLocale: .spanish)
        #expect(similar.results.map(\.title) == ["The Paradise"])
        #expect(transport.capturedRequests.last?.url?.path() == "/3/movie/7/recommendations")
    }

    @Test("readable titles make no extra request")
    func noExtraRequest() async throws {
        respond(spanish: page(#"{"id":2,"adult":false,"title":"Origen"}"#), english: page(""))

        _ = try await TMDBMovieCatalogClient(httpClient: httpClient, apiKey: "test")
            .searchMovies(query: "origen", page: 1, contentLocale: .spanish)

        #expect(languages == ["es-ES"])
    }

    @Test("a failed English request keeps the original titles")
    func englishFailure() async throws {
        respond(spanish: #"{"id":1,"adult":false,"title":"기생충"}"#, english: "not json")

        let movie = try await TMDBMovieCatalogClient(httpClient: httpClient, apiKey: "test")
            .getMovieDetail(id: 1, contentLocale: .spanish)

        #expect(movie.title == "기생충")
    }

    @Test("the calibration card leaves unreadable titles to the catalog")
    func calibrationCard() async throws {
        let json = #"{"id":496243,"adult":false,"title":"Parásitos","original_title":"기생충"}"#
        respond(spanish: json, english: json)

        let metadata = try await DefaultCalibrationMetadataRepository(
            client: TMDBCalibrationMovieMetadataClient(
                httpClient: httpClient, apiKey: "test", contentLocale: .spanish
            )
        ).getMetadata(movieID: 496_243)

        #expect(metadata.title == "Parásitos")
        #expect(metadata.originalTitle.isEmpty)
    }

    private var httpClient: URLSessionHTTPClient {
        URLSessionHTTPClient(
            baseURL: "https://api.themoviedb.org/3",
            session: transport.createMockSession()
        )
    }

    private var languages: [String?] {
        transport.capturedRequests.map(Self.language)
    }

    private func page(_ results: String) -> String {
        #"{"page":1,"total_pages":1,"total_results":1,"results":[\#(results)]}"#
    }

    private func respond(spanish: String, english: String) {
        transport.requestHandler = { request in
            let url = try #require(request.url)
            let response = try #require(HTTPURLResponse(
                url: url,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            ))
            return (response, Data((Self.language(of: request) == "en-US" ? english : spanish).utf8))
        }
    }

    private static func language(of request: URLRequest) -> String? {
        request.url
            .flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?
            .queryItems?
            .first { $0.name == "language" }?
            .value
    }
}
