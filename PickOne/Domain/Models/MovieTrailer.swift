/// A trailer on YouTube, the only site TMDB links to for the movies we checked.
struct MovieTrailer: Equatable, Sendable {
    let youTubeID: String
    /// Two letters, such as `en`.
    let languageCode: String
}
