import Foundation

/// A subscription or free service a viewer can select in a region.
///
/// Provider IDs come from TMDB. The same brand can use a different ID in
/// another country, so an ID is only meaningful together with its region.
struct StreamingService: Hashable, Sendable {
    let providerID: Int
    let name: String
    let logoPath: String?
    let productOrder: Int

    init(providerID: Int, name: String, logoPath: String? = nil, productOrder: Int) {
        self.providerID = providerID
        self.name = name
        self.logoPath = logoPath
        self.productOrder = productOrder
    }

    static let netflix = StreamingService(providerID: 8, name: "Netflix", productOrder: 1)
    static let amazonPrimeVideo = StreamingService(
        providerID: 119,
        name: "Amazon Prime Video",
        productOrder: 2
    )
    static let disneyPlus = StreamingService(providerID: 337, name: "Disney Plus", productOrder: 3)
    static let hboMax = StreamingService(providerID: 1899, name: "HBO Max", productOrder: 4)

    /// The services PickOne supported before the list was downloaded. Profiles
    /// saved then contain only IDs, so these names are still needed to read them.
    static let pilotServices = [netflix, amazonPrimeVideo, disneyPlus, hboMax]

    var displayName: String {
        Self.displayName(for: name)
    }

    /// The name viewers know, when TMDB uses a different one.
    static func displayName(for name: String) -> String {
        switch name {
            case "Amazon Prime Video": "Prime Video"
            case "Disney Plus": "Disney+"
            default: name
        }
    }

    /// Whether its movies need no subscription.
    var isFree: Bool {
        FreeProviders.ids.contains(providerID)
    }

    var isValid: Bool {
        providerID > 0 && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

extension Sequence<StreamingService> {
    func inProductOrder() -> [StreamingService] {
        sorted { ($0.productOrder, $0.providerID) < ($1.productOrder, $1.providerID) }
    }
}
