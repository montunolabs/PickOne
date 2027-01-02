import Foundation
@testable import PickOne
import Testing

@Suite("Movie trailers")
struct MovieTrailerTests {
    @Test("the app's language comes first, then English")
    func language() {
        let videos = [video("english", "en", "US"), video("spanish", "es", "MX", official: false)]

        #expect(select(videos, .spanish) == MovieTrailer(youTubeID: "spanish", languageCode: "es"))
        #expect(select(videos, .english) == MovieTrailer(youTubeID: "english", languageCode: "en"))
        #expect(select([videos[0]], .spanish) == MovieTrailer(youTubeID: "english", languageCode: "en"))
        #expect(select([videos[1]], .english) == nil)
    }

    @Test("the app's country wins, then the official and newest trailer")
    func order() {
        let other = video("mexico", "es", "MX", published: "2026-12-01")
        let unofficial = video("unofficial", "es", "ES", official: false, published: "2026-11-01")
        let old = video("old", "es", "ES", published: "2026-01-01")
        let new = video("new", "es", "ES", published: "2026-06-01")

        #expect(select([other, unofficial], .spanish)?.youTubeID == "unofficial")
        #expect(select([other, unofficial, old, new], .spanish)?.youTubeID == "new")
        #expect(select([new, old, unofficial, other], .spanish)?.youTubeID == "new")
    }

    @Test("anything but a YouTube trailer is ignored")
    func unsuitable() {
        #expect(select([
            video("teaser", "es", "ES", type: "Teaser"),
            video("vimeo", "es", "ES", site: "Vimeo"),
            video("", "es", "ES"),
            video("unknown", nil, nil),
        ], .spanish) == nil)
    }

    @Test("Movie Detail brings its trailer in the same request")
    func request() async throws {
        let transport = MockHTTPTransport()
        transport.requestHandler = { request in
            let url = try #require(request.url)
            let response = try #require(HTTPURLResponse(
                url: url, statusCode: 200, httpVersion: nil, headerFields: nil
            ))
            return (response, Data(#"""
            {"id":1,"adult":false,"title":"Dune","videos":{"results":[{"iso_639_1":"es","iso_3166_1":"ES",
            "key":"abc","site":"YouTube","type":"Trailer","official":true,
            "published_at":"2024-01-01T00:00:00.000Z"}]}}
            """#.utf8))
        }
        let client = TMDBMovieCatalogClient(
            httpClient: URLSessionHTTPClient(
                baseURL: "https://api.themoviedb.org/3",
                session: transport.createMockSession()
            ),
            apiKey: "test"
        )

        let movie = try await MovieMapper.mapDetail(
            from: client.getMovieDetail(id: 1, contentLocale: .spanish),
            contentLocale: .spanish
        )

        #expect(movie.trailer == MovieTrailer(youTubeID: "abc", languageCode: "es"))
        #expect(transport.capturedRequests.count == 1)
        let url = try #require(transport.capturedRequests.first?.url)
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        #expect(query.contains(URLQueryItem(name: "append_to_response", value: "videos")))
        #expect(query.contains(URLQueryItem(name: "include_video_language", value: "es,en")))
    }

    private func select(_ videos: [MovieVideoDTO], _ locale: MovieContentLocale) -> MovieTrailer? {
        MovieTrailerMapper.trailer(from: videos, contentLocale: locale)
    }

    private func video(
        _ key: String,
        _ language: String?,
        _ country: String?,
        official: Bool = true,
        published: String = "2026-01-01",
        site: String = "YouTube",
        type: String = "Trailer"
    ) -> MovieVideoDTO {
        MovieVideoDTO(
            iso6391: language,
            iso31661: country,
            key: key,
            site: site,
            type: type,
            official: official,
            publishedAt: published
        )
    }
}
