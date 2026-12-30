import Foundation
@testable import PickOne
import Testing

struct StreamingServiceLinkTests {
    @Test("each service opens its own search for the title", arguments: [
        (8, "https://www.netflix.com/search?q=El%20padrino%20II"),
        (119, "https://www.primevideo.com/search?phrase=El%20padrino%20II"),
        (9, "https://www.primevideo.com/search?phrase=El%20padrino%20II"),
        (350, "https://tv.apple.com/es/search?term=El%20padrino%20II"),
        (2241, "https://www.movistarplus.es/buscador?q=El%20padrino%20II"),
        (149, "https://www.movistarplus.es/buscador?q=El%20padrino%20II"),
        (63, "https://www.filmin.es/busqueda/texto/El%20padrino%20II?q=El%20padrino%20II"),
        (11, "https://mubi.com/search/films?query=El%20padrino%20II"),
    ])
    func searchesOnTheWeb(providerID: Int, address: String) throws {
        let link = try #require(makeLink(providerID, "El padrino II"))

        #expect(link.url.absoluteString == address)
        #expect(link.websiteURL == nil)
    }

    @Test("services that only search in their app fall back to their home page", arguments: [
        (1899, "https://play.hbomax.com/search?q=Up", "https://www.hbomax.com/"),
        (337, "https://www.disneyplus.com/browse/search?q=Up", "https://www.disneyplus.com/"),
    ])
    func searchesInTheApp(providerID: Int, address: String, website: String) throws {
        let link = try #require(makeLink(providerID, "Up"))

        #expect(link.url.absoluteString == address)
        #expect(link.websiteURL?.absoluteString == website)
    }

    @Test("Apple TV searches in the country of the viewer")
    func appleTVCountry() {
        let link = StreamingServiceLink(providerID: 350, title: "CODA", region: ViewingRegion(code: "MX"))

        #expect(link?.url.absoluteString == "https://tv.apple.com/mx/search?term=CODA")
    }

    @Test("an unknown service or an empty title has no link")
    func noLink() {
        #expect(makeLink(999, "Up") == nil)
        #expect(makeLink(8, "  ") == nil)
    }

    @Test("a slash in the title does not break the Filmin address")
    func filminSlash() {
        #expect(makeLink(63, "50/50")?.url.absoluteString == "https://www.filmin.es/busqueda/texto/50%2050?q=50%2050")
    }

    @Test("reserved characters are part of the title")
    func reservedCharacters() throws {
        let url = try #require(makeLink(8, "Amélie & 50/50?")).url
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)

        #expect(components?.queryItems?.first?.value == "Amélie & 50/50?")
    }

    private func makeLink(_ providerID: Int, _ title: String) -> StreamingServiceLink? {
        StreamingServiceLink(providerID: providerID, title: title, region: .spain)
    }
}
