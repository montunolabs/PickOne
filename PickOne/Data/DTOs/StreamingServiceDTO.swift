import Foundation

/// A region's provider list as TMDB returns it.
struct WatchProviderListResponseDTO: Decodable, Sendable {
    let results: [WatchProviderListingDTO]
}

struct WatchProviderListingDTO: Decodable, Sendable {
    let providerId: Int
    let providerName: String
    let logoPath: String?
    let displayPriority: Int?
    let displayPriorities: [String: Int]?
}

/// The downloaded list of one region. It keeps the raw entries, so a new app
/// version applies its own rules to a list that is already on the device.
struct CachedStreamingServicesDTO: Codable, Equatable, Sendable {
    static let schemaVersion = 1

    struct Listing: Codable, Equatable, Sendable {
        let providerID: Int
        let name: String
        let logoPath: String?
        let regionalPriority: Int
    }

    let schemaVersion: Int
    let regionCode: String
    let fetchedAt: Date
    let listings: [Listing]
}

/// A selected service stored with the profile, so it can be read back even if
/// the source later renames or withdraws it.
struct SelectedStreamingServiceDTO: Codable, Equatable, Sendable {
    let providerID: Int
    let name: String
    let logoPath: String?
    let productOrder: Int

    init(_ service: StreamingService) {
        providerID = service.providerID
        name = service.name
        logoPath = service.logoPath
        productOrder = service.productOrder
    }
}

enum SelectedStreamingServicesError: Error, Equatable, Sendable {
    case invalidSelection
}

enum SelectedStreamingServices {
    /// Data saved before services were downloadable has no details, only the
    /// IDs of the four pilot services.
    static func resolve(
        providerIDs: [Int],
        details: [SelectedStreamingServiceDTO]? = nil
    ) throws -> [StreamingService] {
        let services: [StreamingService]
        if let details {
            services = details.map {
                StreamingService(
                    providerID: $0.providerID,
                    name: $0.name,
                    logoPath: $0.logoPath,
                    productOrder: $0.productOrder
                )
            }
            guard services.map(\.providerID) == providerIDs else {
                throw SelectedStreamingServicesError.invalidSelection
            }
        } else {
            services = try providerIDs.map { id in
                guard let service = StreamingService.pilotServices.first(where: { $0.providerID == id }) else {
                    throw SelectedStreamingServicesError.invalidSelection
                }
                return service
            }
        }
        do {
            try ViewerProfileValidator.validateServices(services)
        } catch {
            throw SelectedStreamingServicesError.invalidSelection
        }
        return services
    }
}
