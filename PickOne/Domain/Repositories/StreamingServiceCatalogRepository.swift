enum StreamingServiceCatalogError: Error, Equatable, Sendable {
    case unavailable
}

protocol StreamingServiceCatalogRepository: Sendable {
    func catalog(for region: ViewingRegion) async throws -> StreamingServiceCatalog
}
