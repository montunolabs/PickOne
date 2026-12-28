import Foundation

struct CalibrationCandidate: Equatable, Sendable {
    let id: Int
    let title: String
    let releaseYear: Int
    let originalLanguage: String
}

struct CalibrationMovieDetail: Equatable, Sendable {
    let id: Int
    let englishTitle: String
    let releaseYear: Int?
    let franchiseID: Int?
}

protocol CalibrationDiscoveryClient: Sendable {
    /// Movies released in the region that fit the slot, most voted first.
    func candidates(
        for slot: CalibrationSlot,
        region: String,
        locale: String,
        date: Date
    ) async throws -> [CalibrationCandidate]

    func detail(movieID: Int) async throws -> CalibrationMovieDetail
}

struct TMDBCalibrationDiscoveryClient: CalibrationDiscoveryClient {
    private static let timeout: TimeInterval = 5
    /// TMDB keywords: superhero, Marvel Cinematic Universe.
    private static let superheroKeywords = "9715|180547"
    /// TMDB release types: limited, theatrical, digital, television.
    private static let regionalReleaseTypes = "2|3|4|6"
    private static let internationalLanguages = ["es", "ko", "fr", "ja", "it", "de", "da", "pt"]

    private let httpClient: any HTTPClient
    private let apiKey: String

    init(httpClient: any HTTPClient, apiKey: String) {
        self.httpClient = httpClient
        self.apiKey = apiKey
    }

    func candidates(
        for slot: CalibrationSlot,
        region: String,
        locale: String,
        date: Date
    ) async throws -> [CalibrationCandidate] {
        let page: CalibrationDiscoveryPageDTO = try await get(
            "discover/movie",
            parameters: parameters(for: slot, region: region, locale: locale, date: date)
        )
        return page.results.compactMap { movie in
            guard movie.posterPath != nil,
                  let year = releaseYear(from: movie.releaseDate),
                  let language = movie.originalLanguage
            else {
                return nil
            }
            return CalibrationCandidate(
                id: movie.id,
                title: movie.title,
                releaseYear: year,
                originalLanguage: language
            )
        }
    }

    func detail(movieID: Int) async throws -> CalibrationMovieDetail {
        let movie: CalibrationMovieDetailDTO = try await get(
            "movie/\(movieID)",
            parameters: ["language": "en-US"]
        )
        // The year comes from here because discover reports the regional
        // release date when a region is set.
        return CalibrationMovieDetail(
            id: movie.id,
            englishTitle: movie.title,
            releaseYear: releaseYear(from: movie.releaseDate),
            franchiseID: movie.belongsToCollection?.id
        )
    }

    private func get<Response: Decodable & Sendable>(
        _ endpoint: String,
        parameters: [String: String]
    ) async throws -> Response {
        try await httpClient.request(
            endpoint: endpoint,
            method: .get,
            parameters: parameters,
            headers: ["Authorization": "Bearer \(apiKey)"],
            timeout: Self.timeout,
            body: nil
        )
    }

    private func parameters(
        for slot: CalibrationSlot,
        region: String,
        locale: String,
        date: Date
    ) -> [String: String] {
        var parameters = [
            "include_adult": "false",
            "include_video": "false",
            "language": locale,
            "primary_release_date.gte": day(yearsAgo: slot.age.oldest, from: date),
            "primary_release_date.lte": day(yearsAgo: slot.age.newest, from: date),
            "region": region,
            "release_date.lte": day(yearsAgo: 0, from: date),
            "sort_by": "vote_count.desc",
            "with_release_type": Self.regionalReleaseTypes,
        ]
        if let genre = slot.genre {
            parameters["with_genres"] = String(genre.rawValue)
        }
        if !slot.excludedGenres.isEmpty {
            parameters["without_genres"] = slot.excludedGenres
                .map { String($0.rawValue) }
                .joined(separator: ",")
        }
        if !slot.allowsSuperheroes {
            parameters["without_keywords"] = Self.superheroKeywords
        }
        let localLanguage = String(locale.prefix { $0 != "-" })
        switch slot.language {
            case .any:
                break
            case .local:
                parameters["with_original_language"] = localLanguage
            case .international:
                parameters["with_original_language"] = Self.internationalLanguages
                    .filter { $0 != localLanguage }
                    .joined(separator: "|")
        }
        return parameters
    }

    private func day(yearsAgo years: Int, from date: Date) -> String {
        let calendar = Calendar(identifier: .gregorian)
        let day = calendar.date(byAdding: .year, value: -years, to: date) ?? date
        let components = calendar.dateComponents([.year, .month, .day], from: day)
        return String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 1,
            components.day ?? 1
        )
    }

    private func releaseYear(from date: String?) -> Int? {
        date.flatMap { Int($0.prefix(4)) }
    }
}
