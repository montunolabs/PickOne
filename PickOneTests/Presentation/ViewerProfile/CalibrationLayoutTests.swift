import CoreGraphics
@testable import PickOne
import Testing

struct CalibrationLayoutTests {
    @Test("the poster goes beside the questions only where the space is wider than tall")
    func sideBySide() {
        #expect(CalibrationLayout.isSideBySide(CGSize(width: 750, height: 310)))
        #expect(CalibrationLayout.isSideBySide(CGSize(width: 816, height: 560)))
        #expect(!CalibrationLayout.isSideBySide(CGSize(width: 402, height: 700)))
        #expect(!CalibrationLayout.isSideBySide(CGSize(width: 371, height: 560)))
    }

    @Test("the poster keeps its shape and leaves most of the width to the questions")
    func posterSize() {
        let short = CalibrationLayout.posterSize(in: CGSize(width: 750, height: 300))
        #expect(short == CGSize(width: 200, height: 300))
        let narrow = CalibrationLayout.posterSize(in: CGSize(width: 500, height: 480))
        #expect(narrow == CGSize(width: 146, height: 219))
    }
}
