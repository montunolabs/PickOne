import Foundation

/// Stores the Home release window. A missing or unknown value falls back to the
/// standard window.
struct UserDefaultsReleaseWindowRepository: ReleaseWindowRepository {
    static let storageKey = "home_release_window_v1"

    private let suiteName: String?

    init(suiteName: String? = nil) {
        self.suiteName = suiteName
    }

    func releaseWindow() -> ReleaseWindow {
        defaults.string(forKey: Self.storageKey)
            .flatMap(ReleaseWindow.init(rawValue:)) ?? .standard
    }

    func save(_ releaseWindow: ReleaseWindow) {
        defaults.set(releaseWindow.rawValue, forKey: Self.storageKey)
    }

    private var defaults: UserDefaults {
        suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }
}
