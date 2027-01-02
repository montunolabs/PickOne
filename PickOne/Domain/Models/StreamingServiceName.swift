import Foundation

/// Reads the names TMDB gives to services, which change with the plan and the country.
enum StreamingServiceName {
    /// Separately paid channels inside another service.
    private static let channelSuffixes = ["amazon channel", "apple tv channel", "roku premium channel"]
    /// Advertising variants, the longest first.
    private static let planSuffixes = [" standard with ads", " with ads"]

    static func isChannel(_ name: String) -> Bool {
        let name = trimmed(name).lowercased()
        return channelSuffixes.contains(where: name.hasSuffix)
    }

    static func isPlanWithAds(_ name: String) -> Bool {
        let name = trimmed(name).lowercased()
        return planSuffixes.contains(where: name.hasSuffix)
    }

    /// The name viewers know, the same for every plan of the service.
    static func normalized(_ name: String) -> String {
        let name = trimmed(name)
        let suffix = planSuffixes.first { name.lowercased().hasSuffix($0) }
        return StreamingService.displayName(for: String(name.dropLast(suffix?.count ?? 0)))
    }

    private static func trimmed(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
