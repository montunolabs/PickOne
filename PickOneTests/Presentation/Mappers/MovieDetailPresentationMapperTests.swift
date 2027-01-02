import Foundation
@testable import PickOne
import Testing

@MainActor
@Suite("MovieDetailPresentationMapper Tests", .serialized)
struct MovieDetailPresentationMapperTests {
    @Test("maps snapshot to presentation model")
    func mapsSnapshotToPresentationModel() {
        let snapshot = MovieDetailSnapshot(
            movie: Movie(
                id: 1,
                title: "Movie A",
                originalTitle: "Movie A",
                overview: "Overview",
                releaseDate: nil,
                runtime: 120,
                rating: 8.0,
                voteCount: 100,
                posterPath: "/posterA.jpg",
                backdropPath: "/backdropA.jpg",
                genres: ["Horror", "Thriller", "Mystery", "Drama"].enumerated().map {
                    Genre(id: $0.offset + 1, name: $0.element)
                },
                tagline: nil,
                trailer: MovieTrailer(youTubeID: "abc", languageCode: "es")
            ),
            similar: [
                MovieSummary(id: 2, title: "Movie B", posterPath: "/posterB.jpg", releaseYear: 2022, rating: 7.4),
            ],
            director: Person(id: 10, name: "Director", profilePath: nil, role: .director),
            topCast: [
                Person(id: 11, name: "Actor", profilePath: "/face.jpg", role: .cast(character: "Hero")),
                Person(id: 12, name: "Extra", profilePath: nil, role: .cast(character: "")),
            ],
            isSimilarUnavailable: false,
            isCreditsUnavailable: true,
            asOf: Date()
        )

        let model = MovieDetailPresentationMapper.map(snapshot: snapshot)

        #expect(model.title == "Movie A")
        #expect(model.runtimeText == MovieDisplayText.runtime(120))
        #expect(model.genresText == "Horror · Thriller · Mystery")
        #expect(model.trailer == MovieTrailer(youTubeID: "abc", languageCode: "es"))
        #expect(model.similar.count == 1)
        #expect(model.isCreditsUnavailable == true)
        #expect(model.directorName == "Director")
        #expect(model.cast.map(\.name) == ["Actor", "Extra"])
        #expect(model.cast.map(\.character) == ["Hero", nil])
        #expect(model.cast[0].photoURL?.absoluteString.hasSuffix("/w185/face.jpg") == true)
        #expect(model.cast[1].photoURL == nil)
        #expect(model.similar[0].posterURL?.absoluteString.contains("posterB.jpg") == true)
    }
}
