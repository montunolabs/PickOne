@testable import PickOne
import Testing

@Suite("Streaming services view model")
@MainActor
struct StreamingServicesViewModelTests {
    @Test("a failed load can be retried, and a refresh failure keeps the list")
    func loadAndRetry() async throws {
        let useCase = CatalogUseCaseStub()
        let sut = StreamingServicesViewModel(getCatalog: useCase)

        await sut.load(region: .spain)
        #expect(sut.state == .failed)

        let catalog = try #require(StreamingServiceCatalog.bundled(for: .spain))
        await useCase.respond(with: catalog)
        await sut.load(region: .spain)
        #expect(sut.state == .loaded(catalog))

        await useCase.respond(with: nil)
        await sut.load(region: .spain)
        #expect(sut.state == .loaded(catalog))

        await sut.load(region: ViewingRegion(code: "MX"))
        #expect(sut.state == .failed, "another country's services must not stay on screen")
    }

    @Test("countries are found by name without accents")
    func countrySearch() {
        let all = ViewingRegion.matches("")
        #expect(all.count == ViewingRegion.supported.count)
        #expect(ViewingRegion.matches(" \(ViewingRegion.spain.localizedName) ").contains(.spain))
        #expect(ViewingRegion.matches("no such country").isEmpty)
    }

    @Test("search ignores case and accents and finds both names of a service")
    func search() {
        let services = StreamingService.pilotServices + [
            StreamingService(providerID: 393, name: "FlixOlé", productOrder: 20),
        ]
        func ids(_ query: String) -> [Int] {
            StreamingServicesViewModel.matches(query, in: services).map(\.providerID)
        }
        #expect(ids(" flixole ") == [393])
        #expect(ids("disney+") == [337])
        #expect(ids("disney plus") == [337])
        #expect(ids("nothing").isEmpty)
        #expect(ids("").count == 5)
    }
}

private actor CatalogUseCaseStub: GetStreamingServiceCatalogUseCase {
    private var catalog: StreamingServiceCatalog?

    func respond(with catalog: StreamingServiceCatalog?) {
        self.catalog = catalog
    }

    func execute(region _: ViewingRegion) async throws -> StreamingServiceCatalog {
        guard let catalog else { throw StreamingServiceCatalogError.unavailable }
        return catalog
    }
}
