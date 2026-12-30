import Foundation
@testable import PickOne
import Testing

struct MovieMapperDetailTests {
    @Test("a runtime TMDB does not know yet is absent instead of zero", arguments: [(0, nil), (107, 107)])
    func runtime(received: Int, expected: Int?) throws {
        let json = #"{"adult":false,"id":1620662,"title":"The Champs","runtime":\#(received)}"#
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let movie = try MovieMapper.mapDetail(from: decoder.decode(MovieDetailDTO.self, from: Data(json.utf8)))

        #expect(movie.runtime == expected)
    }
}
