/// A fixed list, so UI journeys do not depend on the network.
struct UITestingStreamingServiceCatalog: StreamingServiceCatalogRepository {
    func catalog(for region: ViewingRegion) -> StreamingServiceCatalog {
        StreamingServiceCatalog(
            region: region,
            featured: StreamingService.pilotServices,
            others: [
                StreamingService(providerID: 63, name: "Filmin", productOrder: 10),
                StreamingService(providerID: 11, name: "MUBI", productOrder: 20),
            ]
        )
    }
}
