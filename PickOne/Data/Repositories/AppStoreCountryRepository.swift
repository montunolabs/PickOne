import Foundation
import StoreKit

/// Reads the country on the device. It asks for no permission and sends nothing.
struct AppStoreCountryRepository: StoreCountryRepository {
    private let countryCode: @Sendable () async -> String?
    private let timeout: Duration

    init(
        countryCode: @escaping @Sendable () async -> String? = { await Storefront.current?.countryCode },
        timeout: Duration = .seconds(2)
    ) {
        self.countryCode = countryCode
        self.timeout = timeout
    }

    func region() async -> ViewingRegion? {
        guard let code = await countryCodeInTime(), let region = Self.region(storeCode: code) else {
            return nil
        }
        return region.isSupported ? region : nil
    }

    /// The first answer wins, so a slow store never holds onboarding back.
    private func countryCodeInTime() async -> String? {
        let (answers, continuation) = AsyncStream.makeStream(of: String?.self)
        let request = Task { await continuation.yield(countryCode()) }
        let limit = Task {
            try await Task.sleep(for: timeout)
            continuation.yield(nil)
        }
        defer {
            request.cancel()
            limit.cancel()
        }
        for await answer in answers {
            return answer
        }
        return nil
    }

    /// The store uses three letters (ESP) and the rest of PickOne two (ES).
    private static func region(storeCode: String) -> ViewingRegion? {
        // Kosovo has no official code, so Foundation does not convert it.
        if storeCode == "XKS" { return ViewingRegion(code: "XK") }
        return Locale(identifier: "en_\(storeCode)").region.map { ViewingRegion(code: $0.identifier) }
    }
}
