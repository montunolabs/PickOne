@testable import PickOne
import Testing

@Suite("Viewer profile copy tests")
struct ViewerProfileCopyTests {
    @Test("accepted onboarding, reset, and recovery copy is exact")
    func acceptedCopy() {
        #expect(ViewerProfileCopy.progress == "8 taste signals help us start with more confidence.")
        #expect(ViewerProfileCopy.lowSignalTitle == "Want to rate a few more?")
        #expect(ViewerProfileCopy
            .lowSignalBody ==
            "We can start broadly with what you have told us, or you can rate a few more movies first.")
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
