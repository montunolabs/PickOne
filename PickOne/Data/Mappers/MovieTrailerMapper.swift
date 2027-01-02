import Foundation

enum MovieTrailerMapper {
    /// The app's language first, then English. Within a language, the trailer
    /// for the app's own country, then the official and newest one.
    static func trailer(from videos: [MovieVideoDTO], contentLocale: MovieContentLocale) -> MovieTrailer? {
        let country = contentLocale.locale.region?.identifier
        let trailers = videos.filter { $0.site == "YouTube" && $0.type == "Trailer" && !$0.key.isEmpty }
        for code in [contentLocale.languageCode, MovieContentLocale.english.languageCode] {
            let best = trailers.filter { $0.iso6391 == code }.max { rank($0, country) < rank($1, country) }
            if let best { return MovieTrailer(youTubeID: best.key, languageCode: code) }
        }
        return nil
    }

    private static func rank(_ video: MovieVideoDTO, _ country: String?) -> (Int, Int, String) {
        (video.iso31661 == country ? 1 : 0, video.official == true ? 1 : 0, video.publishedAt ?? "")
    }
}
