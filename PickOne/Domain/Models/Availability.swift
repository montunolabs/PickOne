import Foundation

struct AvailabilityViewingContext: Equatable, Sendable {
    let region: ViewingRegion
    let selectedServices: [StreamingService]
}

enum AvailabilityMonetizationType: Sendable {
    case flatrate
    case rent
    case buy
    case ads
    case free
}

struct ProviderOfferEvidence: Equatable, Sendable {
    let providerID: Int
    let sourceName: String
    let logoPath: String?
}

struct RegionalAvailabilityEvidence: Equatable, Sendable {
    let movieID: Int
    let region: ViewingRegion
    let watchURL: String?
    let flatrate: [ProviderOfferEvidence]
    let rent: [ProviderOfferEvidence]
    let buy: [ProviderOfferEvidence]
    let ads: [ProviderOfferEvidence]
    let free: [ProviderOfferEvidence]

    func offers(for type: AvailabilityMonetizationType) -> [ProviderOfferEvidence] {
        switch type {
            case .flatrate:
                flatrate
            case .rent:
                rent
            case .buy:
                buy
            case .ads:
                ads
            case .free:
                free
        }
    }

    /// Everything a provider shows without renting or buying the movie.
    var includedOffers: [ProviderOfferEvidence] {
        Self.unique(flatrate + free + ads)
    }

    /// What anyone can watch without a subscription.
    var freeOffers: [ProviderOfferEvidence] {
        Self.unique(free + ads)
    }

    private static func unique(_ offers: [ProviderOfferEvidence]) -> [ProviderOfferEvidence] {
        var seen = Set<Int>()
        return offers.filter { seen.insert($0.providerID).inserted }
    }
}

struct VerifiedAvailabilityEvidence: Equatable, Sendable {
    let regionalEvidence: RegionalAvailabilityEvidence
    let verifiedAt: Date

    func isFresh(
        at date: Date,
        freshnessInterval: TimeInterval = AvailabilityFreshness.interval
    ) -> Bool {
        date.timeIntervalSince(verifiedAt) <= freshnessInterval
    }

    var validTMDBWatchURL: URL? {
        guard
            let rawURL = regionalEvidence.watchURL,
            let url = URL(string: rawURL),
            url.scheme?.lowercased() == "https",
            let host = url.host?.lowercased(),
            host == "www.themoviedb.org" || host == "themoviedb.org"
        else {
            return nil
        }
        return url
    }
}

struct EligibleStreamingProvider: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let logoPath: String?
    let productOrder: Int
}

enum AvailabilityUnknownReason: Equatable, Sendable {
    case regionalEvidenceMissing
    case verificationFailed
    case viewingContextUnavailable
}

enum AvailabilityOutcome: Equatable, Sendable {
    case eligible(
        providers: [EligibleStreamingProvider],
        evidence: VerifiedAvailabilityEvidence
    )
    case ineligible(evidence: VerifiedAvailabilityEvidence)
    case unknown(reason: AvailabilityUnknownReason)

    var isEligibleForRecommendation: Bool {
        if case .eligible = self {
            return true
        }
        return false
    }

    var evidence: VerifiedAvailabilityEvidence? {
        switch self {
            case let .eligible(_, evidence), let .ineligible(evidence):
                evidence
            case .unknown:
                nil
        }
    }

    /// Evidence that the movie can be watched without paying more: in a selected
    /// service, or for free in one the viewer did not select.
    var watchableEvidence: VerifiedAvailabilityEvidence? {
        switch self {
            case let .eligible(_, evidence):
                evidence
            case let .ineligible(evidence):
                evidence.regionalEvidence.freeOffers.isEmpty ? nil : evidence
            case .unknown:
                nil
        }
    }
}

enum AvailabilityFreshness {
    static let interval: TimeInterval = 24 * 60 * 60
}

enum PlaybackOptionsPreparation: Equatable, Sendable {
    case open(URL)
    case updatedOutcome(AvailabilityOutcome)
    case unavailable
}
