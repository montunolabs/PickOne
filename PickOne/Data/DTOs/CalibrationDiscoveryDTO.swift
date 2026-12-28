struct CalibrationDiscoveryPageDTO: Decodable, Sendable {
    let results: [CalibrationDiscoveryMovieDTO]
}

struct CalibrationDiscoveryMovieDTO: Decodable, Sendable {
    let id: Int
    let originalLanguage: String?
    let posterPath: String?
    let releaseDate: String?
    let title: String
}

struct CalibrationMovieDetailDTO: Decodable, Sendable {
    struct Collection: Decodable, Sendable {
        let id: Int
    }

    let belongsToCollection: Collection?
    let id: Int
    let releaseDate: String?
    let title: String
}
