import Foundation

extension OtherCountries {
    /// One line for each of the viewer's first two services, or one that says
    /// only other services include it.
    var summary: [String] {
        guard !viewerServices.isEmpty else {
            return [String(localized: "In \(countries.count) countries, with other services")]
        }
        return viewerServices.prefix(2).map { service in
            let names = Self.byName(countries(including: service)).map(\.region.localizedName)
            let place = names.count > 2
                ? String(localized: "\(names.count) countries")
                : names.formatted(.list(type: .and))
            return "\(service): \(place)"
        }
    }

    /// The countries to list, by name. A search looks in all of them, whatever
    /// the selected service.
    func matches(_ query: String, service: String?) -> [CountryAvailability] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            return Self.byName(service.map(countries(including:)) ?? countries)
        }
        return Self.byName(countries.filter { $0.region.localizedName.localizedStandardContains(query) })
    }

    /// The viewer's services first.
    func orderedServices(_ country: CountryAvailability) -> [String] {
        let mine = viewerServices.filter(country.services.contains)
        return mine + country.services.filter { !mine.contains($0) }
    }

    private static func byName(_ countries: [CountryAvailability]) -> [CountryAvailability] {
        countries.sorted {
            $0.region.localizedName.localizedStandardCompare($1.region.localizedName) == .orderedAscending
        }
    }
}
