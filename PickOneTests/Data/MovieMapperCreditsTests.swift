@testable import PickOne
import Testing

struct MovieMapperCreditsTests {
    @Test("a person with two characters appears once, in billing order")
    func uniqueCast() {
        let dto = CreditsResponseDTO(
            id: 1,
            cast: [
                member(id: 2, character: "Second", order: 1),
                member(id: 1, character: "Lead", order: 0),
                member(id: 1, character: "Twin", order: 2),
            ],
            crew: []
        )

        let credits = MovieMapper.mapCredits(from: dto)

        #expect(credits.topCast.map(\.id) == [1, 2])
        #expect(credits.topCast.first?.role == .cast(character: "Lead"))
    }

    private func member(id: Int, character: String, order: Int) -> CastMemberDTO {
        CastMemberDTO(
            adult: nil, gender: nil, id: id, knownForDepartment: nil, name: "Actor \(id)",
            originalName: nil, popularity: nil, profilePath: nil, castId: nil,
            character: character, creditId: nil, order: order
        )
    }
}
