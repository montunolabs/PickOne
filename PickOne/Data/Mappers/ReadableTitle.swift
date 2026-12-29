/// TMDB returns the original title when a movie has none in the requested
/// language, which can be in a script the viewer cannot read.
enum ReadableTitle {
    static func isReadable(_ title: String) -> Bool {
        !title.contains(/[\p{L}&&[^\p{Script=Latin}]]/)
    }

    /// Replaces unreadable titles with the English ones. Makes no request when
    /// every title is readable, and keeps the original titles if it fails.
    static func resolve<Movie: TitledMovieDTO>(
        _ movies: [Movie],
        language: String,
        loadEnglish: (_ language: String) async throws -> [Movie]
    ) async throws -> [Movie] {
        let english = MovieContentLocale.english.rawValue
        guard language != english, movies.contains(where: { !isReadable($0.title) }) else {
            return movies
        }
        let translations: [Movie]
        do {
            translations = try await loadEnglish(english)
        } catch {
            try Task.checkCancellation()
            return movies
        }
        let titles = Dictionary(translations.map { ($0.id, $0.title) }) { first, _ in first }
        return movies.map { movie in
            guard !isReadable(movie.title), let title = titles[movie.id], !title.isEmpty else {
                return movie
            }
            var movie = movie
            movie.title = title
            return movie
        }
    }
}

protocol TitledMovieDTO: Sendable {
    var id: Int { get }
    var title: String { get set }
}

extension MovieListItemDTO: TitledMovieDTO {}
extension MovieDetailDTO: TitledMovieDTO {}
extension DecisionCandidateItemDTO: TitledMovieDTO {}
