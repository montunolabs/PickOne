import Foundation

/// A country and the services that include the movie there, without renting or buying it.
struct CountryAvailability: Equatable, Sendable {
    let region: ViewingRegion
    /// Names viewers know, without repeats.
    let services: [String]
}

/// Where else a movie is included, outside the viewer's country.
struct OtherCountries: Equatable, Sendable {
    let countries: [CountryAvailability]
    /// The viewer's services that include it in some other country, in their order.
    let viewerServices: [String]

    /// `nil` when no other country includes the movie.
    init?(_ all: [CountryAvailability], context: AvailabilityViewingContext) {
        let countries = all.filter { $0.region != context.region && !$0.services.isEmpty }
        guard !countries.isEmpty else { return nil }
        let included = Set(countries.flatMap(\.services))
        var seen = Set<String>()
        self.countries = countries
        // A service can have another ID in another country, so its name decides.
        viewerServices = context.selectedServices.inProductOrder()
            .map { StreamingServiceName.normalized($0.name) }
            .filter { included.contains($0) && seen.insert($0).inserted }
    }

    func countries(including service: String) -> [CountryAvailability] {
        countries.filter { $0.services.contains(service) }
    }
}
