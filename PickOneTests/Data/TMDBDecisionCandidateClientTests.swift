import Foundation
@testable import PickOne
import Testing

@Suite("TMDB decision candidate client tests")
struct TMDBDecisionCandidateClientTests {
    private let transport = MockHTTPTransport()

    @Test("Discover uses accepted Spanish region and provider recall filters")
    func requestsAcceptedRecallFilters() async throws {
        transport.setSuccessResponse(data: responseData)
        let sut = TMDBDecisionCandidateClient(
            httpClient: URLSessionHTTPClient(
                baseURL: "https://api.themoviedb.org/3",
                session: transport.createMockSession()
            ),
            apiKey: "test-token",
            contentLocale: .spanish
        )
        let context = try #require(DecisionCandidateContext(
            region: .spain,
            selectedProviderIDs: [337, 8, 337]
        ))

        let response = try await sut.discoverPage(4, context: context)

        #expect(response.results.first?.id == 42)
        #expect(response.results.first?.popularity == 999)
        let request = try #require(transport.capturedRequests.first)
        let requestURL = try #require(request.url)
        let query = try #require(
            URLComponents(url: requestURL, resolvingAgainstBaseURL: false)?
                .queryItems
        )
        let values = Dictionary(uniqueKeysWithValues: query.compactMap { item in
            item.value.map { (item.name, $0) }
        })
        #expect(request.url?.path == "/3/discover/movie")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-token")
        #expect(values["language"] == "es-ES")
        #expect(values["region"] == nil, "region would return regional release dates")
        #expect(values["watch_region"] == "ES")
        #expect(values["page"] == "4")
        #expect(values["include_adult"] == "false")
        #expect(values["include_video"] == "false")
        #expect(values["with_watch_monetization_types"] == "flatrate|free|ads")
        #expect(values["with_watch_providers"] == "8|337")
        #expect(values["sort_by"] == "popularity.desc")
        #expect(values["primary_release_date.gte"] == nil)
    }

    @Test("A release cutoff, country, and language reach the request")
    func requestsReleaseCutoff() async throws {
        transport.setSuccessResponse(data: responseData)
        let sut = TMDBDecisionCandidateClient(
            httpClient: URLSessionHTTPClient(
                baseURL: "https://api.themoviedb.org/3",
                session: transport.createMockSession()
            ),
            apiKey: "test-token",
            contentLocale: .english
        )
        let context = try #require(DecisionCandidateContext(
            region: ViewingRegion(code: "MX"),
            selectedProviderIDs: [8],
            releaseCutoff: ReleaseCutoff(year: 2024, month: 2, day: 6)
        ))

        _ = try await sut.discoverPage(4, context: context)

        let requestURL = try #require(transport.capturedRequests.first?.url)
        let query = URLComponents(url: requestURL, resolvingAgainstBaseURL: false)?.queryItems
        #expect(query?.first { $0.name == "primary_release_date.gte" }?.value == "2024-02-06")
        #expect(query?.first { $0.name == "watch_region" }?.value == "MX")
        #expect(query?.first { $0.name == "language" }?.value == "en-US")
    }

    @Test("taste queries keep the viewer's services and add their own filters", arguments: [
        (query: DecisionCandidateQuery.popular(genreID: 27), expected: [
            "with_genres": "27", "sort_by": "popularity.desc", "page": "1",
        ]),
        (query: .topRated(genreID: 27), expected: [
            "with_genres": "27", "sort_by": "vote_average.desc", "vote_count.gte": "50",
        ]),
        (query: .themed(keywordIDs: [10, 20], page: 2), expected: [
            "with_keywords": "10|20", "page": "2",
        ]),
    ])
    func requestsTasteQueries(query: DecisionCandidateQuery, expected: [String: String]) async throws {
        transport.setSuccessResponse(data: responseData)
        let sut = TMDBDecisionCandidateClient(
            httpClient: URLSessionHTTPClient(
                baseURL: "https://api.themoviedb.org/3",
                session: transport.createMockSession()
            ),
            apiKey: "test-token",
            contentLocale: .spanish
        )

        _ = try await sut.discover(query, context: #require(DecisionCandidateContext(
            region: .spain,
            selectedProviderIDs: [8]
        )))

        let url = try #require(transport.capturedRequests.first?.url)
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        #expect(items.first { $0.name == "with_watch_providers" }?.value == "8")
        for (name, value) in expected {
            #expect(items.first { $0.name == name }?.value == value)
        }
    }

    @Test("The mood narrows every catalog request", arguments: [
        (mood: TonightMood.laugh, expected: ["with_genres": "35", "without_genres": "27", "with_runtime.gte": "60"]),
        (mood: .tension, expected: ["with_genres": "53|80|9648", "without_genres": "27,35"]),
        (mood: .scare, expected: ["with_genres": "27", "without_genres": "16,10751"]),
        (mood: .action, expected: ["with_genres": "28|12"]),
        (mood: .short, expected: ["with_runtime.gte": "60", "with_runtime.lte": "99"]),
    ])
    func requestsMood(mood: TonightMood, expected: [String: String]) async throws {
        transport.setSuccessResponse(data: responseData)
        let sut = TMDBDecisionCandidateClient(
            httpClient: URLSessionHTTPClient(
                baseURL: "https://api.themoviedb.org/3",
                session: transport.createMockSession()
            ),
            apiKey: "test-token",
            contentLocale: .spanish
        )
        let context = try #require(DecisionCandidateContext(
            region: .spain, selectedProviderIDs: [8], mood: mood
        ))

        _ = try await sut.discoverPage(1, context: context)
        _ = try await sut.discover(.bestRated, context: context)

        let requests = transport.capturedRequests.compactMap(\.url).map { url in
            URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        }
        #expect(requests.count == 2)
        for items in requests {
            for (name, value) in expected {
                #expect(items.first { $0.name == name }?.value == value)
            }
        }
        #expect(requests.last?.first { $0.name == "sort_by" }?.value == "vote_average.desc")
    }

    private var responseData: Data {
        Data(
            """
            {
              "page": 4,
              "results": [
                {
                  "id": 42,
                  "title": "Título localizado",
                  "popularity": 999,
                  "genre_ids": [18],
                  "release_date": "2024-06-10",
                  "vote_average": 7.8,
                  "vote_count": 1200
                }
              ]
            }
            """.utf8
        )
    }
}
