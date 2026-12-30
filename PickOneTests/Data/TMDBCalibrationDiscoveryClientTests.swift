import Foundation
@testable import PickOne
import Testing

@Suite("TMDB calibration discovery client")
struct TMDBCalibrationDiscoveryClientTests {
    private static let date = Date(timeIntervalSince1970: 1_798_416_000) // 2026-12-28
    private let transport = MockHTTPTransport()

    @Test("a genre slot asks for the most voted movies released in the region")
    func genreSlotQuery() async throws {
        let query = try await query(
            for: CalibrationSlot(genre: .comedy, age: .established(12))
        )

        #expect(query["sort_by"] == "vote_count.desc")
        #expect(query["with_genres"] == "35")
        #expect(query["without_genres"] == "16")
        #expect(query["without_keywords"] == "9715|180547")
        #expect(query["primary_release_date.gte"]?.hasPrefix("2014-12-2") == true)
        #expect(query["primary_release_date.lte"]?.hasPrefix("2024-12-2") == true)
        #expect(query["release_date.lte"]?.hasPrefix("2026-12-2") == true)
        #expect(query["region"] == "ES")
        #expect(query["language"] == "es-ES")
        #expect(query["with_original_language"] == nil)
    }

    @Test("language slots follow the country, with the codes TMDB uses")
    func languageSlotQueries() async throws {
        let local = CalibrationSlot(genre: nil, age: .upTo(20), language: .local)
        let international = CalibrationSlot(genre: nil, age: .upTo(20), language: .international)

        #expect(try await query(for: local)["with_original_language"] == "es")
        #expect(
            try await query(for: international)["with_original_language"] == "ko|fr|ja|it|de|da|pt"
        )
        #expect(try await query(for: local)["with_genres"] == nil)
        for (region, language) in [("US", "en"), ("NO", "no"), ("PH", "tl"), ("HK", "zh|cn"), ("BR", "pt")] {
            #expect(try await query(for: local, region: region)["with_original_language"] == language)
        }
    }

    @Test("one slot accepts superheroes and animation excludes no genre")
    func slotExceptions() async throws {
        #expect(try await query(for: CalibrationSlot.ordered[0])["without_keywords"] == nil)
        #expect(try await query(for: CalibrationSlot.ordered[4])["without_genres"] == nil)
    }

    @Test("movies without a poster or a release date are skipped")
    func skipsIncompleteMovies() async throws {
        let json = #"""
        {"page":1,"results":[
        {"id":1,"title":"Origen","original_language":"en","poster_path":"/a.jpg","release_date":"2010-08-06"},
        {"id":2,"title":"Sin póster","original_language":"en","poster_path":null,"release_date":"2010-08-06"},
        {"id":3,"title":"Sin fecha","original_language":"en","poster_path":"/c.jpg","release_date":""}]}
        """#
        transport.setSuccessResponse(data: Data(json.utf8))

        let movies = try await makeSUT().candidates(
            for: CalibrationSlot.ordered[1],
            region: "ES",
            locale: "es-ES",
            date: Self.date
        )

        #expect(movies == [
            CalibrationCandidate(id: 1, title: "Origen", releaseYear: 2010, originalLanguage: "en"),
        ])
    }

    @Test("a country with few releases is completed with movies from anywhere")
    func widensShortSlots() async throws {
        transport.requestHandler = { request in
            let query = request.url?.query() ?? ""
            let ids = if query.contains("region=") {
                1 ... 2
            } else if query.contains("with_original_language") {
                2 ... 3
            } else {
                3 ... 9
            }
            let movies = ids.map { id in
                #"{"id":\#(id),"title":"T","original_language":"sw","poster_path":"/a.jpg","release_date":"2010-08-06"}"#
            }
            let url = try #require(request.url)
            let response = try #require(HTTPURLResponse(
                url: url, statusCode: 200, httpVersion: nil, headerFields: nil
            ))
            return (response, Data(#"{"page":1,"results":[\#(movies.joined(separator: ","))]}"#.utf8))
        }

        let movies = try await makeSUT().candidates(
            for: CalibrationSlot(genre: nil, age: .upTo(20), language: .local),
            region: "UG",
            locale: "en-US",
            date: Self.date
        )

        #expect(movies.map(\.id) == Array(1 ... 9), "local releases come first")
        #expect(transport.capturedRequests.count == 3)
        let last = transport.capturedRequests.last?.url?.query() ?? ""
        #expect(!last.contains("release_type"))
    }

    @Test("the detail gives the English title, original year and franchise")
    func detail() async throws {
        let json = #"""
        {"id":120,"title":"The Lord of the Rings","release_date":"2001-12-18","belongs_to_collection":{"id":119}}
        """#
        transport.setSuccessResponse(data: Data(json.utf8))

        let detail = try await makeSUT().detail(movieID: 120)

        #expect(detail == CalibrationMovieDetail(
            id: 120,
            englishTitle: "The Lord of the Rings",
            releaseYear: 2001,
            franchiseID: 119
        ))
        let request = try #require(transport.capturedRequests.last)
        #expect(request.url?.path == "/3/movie/120")
        #expect(request.url?.query()?.contains("language=en-US") == true)
    }

    private func makeSUT() -> TMDBCalibrationDiscoveryClient {
        TMDBCalibrationDiscoveryClient(
            httpClient: URLSessionHTTPClient(
                baseURL: "https://api.themoviedb.org/3",
                session: transport.createMockSession()
            ),
            apiKey: "test-token"
        )
    }

    /// The first request for the slot; an empty answer is followed by wider ones.
    private func query(
        for slot: CalibrationSlot,
        region: String = "ES"
    ) async throws -> [String: String] {
        let previous = transport.capturedRequests.count
        transport.setSuccessResponse(data: Data(#"{"page":1,"results":[]}"#.utf8))
        _ = try await makeSUT().candidates(
            for: slot,
            region: region,
            locale: "es-ES",
            date: Self.date
        )
        let request = try #require(transport.capturedRequests.dropFirst(previous).first)
        let url = try #require(request.url)
        #expect(url.path == "/3/discover/movie")
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return Dictionary(items.map { ($0.name, $0.value ?? "") }) { $1 }
    }
}
