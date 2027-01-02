@testable import PickOne
import Testing

@Suite("Trailer page")
struct TrailerPageTests {
    @Test("the app identifies itself to YouTube with its bundle ID in lowercase")
    func origin() {
        let page = page()

        #expect(page.origin == "https://com.example.app")
        #expect(page.html.contains("origin: 'https://com.example.app'"))
    }

    @Test("only YouTube's characters reach the page")
    func videoID() {
        #expect(page(id: "a-B_9").html.contains("videoId: 'a-B_9'"))
        #expect(page(id: "a');alert('b").html.contains("videoId: 'aalertb'"))
    }

    @Test("a trailer in another language asks for subtitles")
    func subtitles() {
        #expect(page(language: "en").html.contains("cc_lang_pref: 'es'"))
        #expect(!page(language: "es").html.contains("cc_lang_pref"))
    }

    private func page(id: String = "abc", language: String = "es") -> TrailerPage {
        TrailerPage(
            trailer: MovieTrailer(youTubeID: id, languageCode: language),
            languageCode: "es",
            bundleID: "com.Example.App"
        )
    }
}
