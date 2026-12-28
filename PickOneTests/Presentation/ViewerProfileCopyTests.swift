@testable import PickOne
import Testing

@Suite("Viewer profile copy tests")
struct ViewerProfileCopyTests {
    @Test("accepted onboarding, reset, and recovery copy is exact")
    func acceptedCopy() {
        #expect(ViewerProfileCopy.lowSignalTitle == "We need a few more clues")
        #expect(ViewerProfileCopy
            .lowSignalBody ==
            "You know few of these movies. Rate some more for better picks, or start now and we'll learn along the way.")
        #expect(ViewerProfileCopy.resetTitle == "Reset preferences?")
        #expect(ViewerProfileCopy
            .resetBody ==
            "This removes your streaming services and movie calibration. Your Watchlist and Search History will stay.")
        #expect(ViewerProfileCopy.unsupportedTitle == "Preferences need to be reset")
        #expect(ViewerProfileCopy.unsupportedBody ==
            "This saved movie data version isn't supported by this build. You can try again or reset all movie data.")
        #expect(ViewerProfileCopy.corruptTitle == "Preferences couldn't be read")
        #expect(ViewerProfileCopy.corruptBody ==
            "Your saved movie data is damaged and couldn't be recovered. You can try again or reset all movie data.")
    }
}
