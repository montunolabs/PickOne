final class DefaultCalibrationMetadataRepository: CalibrationMovieMetadataRepository {
    private let client: CalibrationMovieMetadataClient

    init(client: CalibrationMovieMetadataClient) {
        self.client = client
    }

    func getMetadata(movieID: Int) async throws -> CalibrationMovieMetadata {
        // An empty value makes the card use the title from the catalog.
        let movie = try await MovieMapper.mapDetail(from: client.getMovieDetail(id: movieID))
        return CalibrationMovieMetadata(
            title: ReadableTitle.isReadable(movie.title) ? movie.title : "",
            originalTitle: ReadableTitle.isReadable(movie.originalTitle) ? movie.originalTitle : "",
            releaseYear: movie.releaseYear,
            posterPath: movie.posterPath
        )
    }
}
