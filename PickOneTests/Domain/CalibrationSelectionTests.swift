@testable import PickOne
import Testing

@Suite("Calibration selection")
struct CalibrationSelectionTests {
    @Test("the slots fill every block and keep one place for superheroes")
    func slotsMatchCatalogContract() {
        let blocks = CalibrationSlot.ordered.indices.map(CalibrationSlot.block)

        #expect(blocks.count(where: { $0 == .primary }) == CalibrationCatalogValidator.primaryCount)
        #expect(blocks.count(where: { $0 == .reserve }) == CalibrationCatalogValidator.reserveCount)
        #expect(
            blocks.count(where: { $0 == .optionalExtension })
                == CalibrationCatalogValidator.optionalExtensionCount
        )
        #expect(CalibrationSlot.ordered.count(where: \.allowsSuperheroes) == 1)
        #expect(CalibrationSlot.ordered.count(where: { $0.age == .recent }) == 5)
        #expect(CalibrationSlot.ordered.prefix(8).contains { $0.language == .international })
    }

    @Test("only the six best-known movies of a slot compete")
    func shortlistIsShuffled() {
        let sut = CalibrationSelection(
            candidates: [Array(1 ... 10)],
            ratedMovieIDs: [],
            shuffle: { $0.reversed() }
        )

        #expect(sut.movieIDs(franchises: [:]) == [6])
    }

    @Test("a movie fills one slot only")
    func moviesAreNotRepeated() {
        let sut = selection([[1, 2], [1, 2], [1, 2, 3]])

        #expect(sut.movieIDs(franchises: [:]) == [1, 2, 3])
    }

    @Test("a franchise fills one slot only")
    func franchisesAreNotRepeated() {
        let sut = selection([[1, 2], [3, 4]])

        #expect(sut.movieIDs(franchises: [1: 90, 3: 90]) == [1, 4])
        #expect(sut.movieIDs(franchises: [1: 90, 3: 91]) == [1, 3])
    }

    @Test("rated movies are used only when nothing else is left")
    func ratedMoviesComeLast() {
        #expect(selection([[1, 2, 3]], rated: [1, 2]).movieIDs(franchises: [:]) == [3])
        #expect(selection([[1, 2], [2]], rated: [1, 2]).movieIDs(franchises: [:]) == [1, 2])
    }

    @Test("a slot without candidates yields no selection")
    func exhaustedSlot() {
        #expect(selection([[1], [1]]).movieIDs(franchises: [:]) == nil)
        #expect(selection([[1], []]).movieIDs(franchises: [:]) == nil)
    }

    private func selection(_ candidates: [[Int]], rated: Set<Int> = []) -> CalibrationSelection {
        CalibrationSelection(candidates: candidates, ratedMovieIDs: rated, shuffle: { $0 })
    }
}
