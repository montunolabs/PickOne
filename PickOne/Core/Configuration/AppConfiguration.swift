//
//  AppConfiguration.swift
//  PickOne
//
//  Created by PickOne Team
//

import Foundation

/// Configuration for the application
/// Centralized access to API keys and environment settings
struct AppConfiguration {
    static let isUITesting = ProcessInfo.processInfo.arguments.contains("-ui-testing")
    static let isUnitTesting = detectsUnitTestHost(
        in: ProcessInfo.processInfo.environment
    )
    static let resetsViewerProfileForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-reset-viewer-profile"
    )
    static let failsFirstHomeFeedbackForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-feedback-fails-once"
    )
    static let usesHomeRecoveryScenarioForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-recovery"
    )
    static let usesHomeCompositionScenarioForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-composition"
    )
    static let usesHomeTwoCardsForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-two-cards"
    )
    static let usesHomeTwoProvidersForUITests = isUITesting && ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-two-providers"
    )
    static let usesHomeFourProvidersForUITests = isUITesting && ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-four-providers"
    )
    static let usesHomeReferenceCopyForUITests = isUITesting && ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-reference-copy"
    )
    static let usesHomePosterScenarioForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-poster"
    )
    static let usesHomeBrightBackdropForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-bright-backdrop"
    )
    static let usesHomeDarkBackdropForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-dark-backdrop"
    )
    static let holdsHomePickNoticeForUITests = isUITesting && ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-hold-home-pick-notice"
    )
    /// Outlasts every step of a UI journey on a slow CI runner, where more than
    /// 20 seconds can pass between a Pick and the last check of its notice.
    static let heldHomeNoticeDuration: Duration = .seconds(90)
    static let usesReducedHomeAccessibilityForUITests = isUITesting && ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-reduced-accessibility"
    )
    static let resetsHomeRecoveryScenarioForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-recovery-reset"
    )
    static let cleansHomeRecoveryScenarioForUITests = ProcessInfo.processInfo.arguments.contains(
        "-ui-testing-home-recovery-cleanup"
    )

    #if DEBUG
        static let runsProgressiveRecallDeviceDiagnostics = ProcessInfo.processInfo.arguments.contains(
            "-progressive-recall-device-diagnostics"
        )
    #else
        static let runsProgressiveRecallDeviceDiagnostics = false
    #endif

    static func detectsUnitTestHost(in environment: [String: String]) -> Bool {
        environment["XCTestConfigurationFilePath"] != nil
    }

    // MARK: - TMDB Configuration

    /// The Movie Database API Key
    /// Loaded from Info.plist (injected via xcconfig at build time)
    /// Get your key at: https://developer.themoviedb.org/reference/getting-started
    static let tmdbAPIKey: String = {
        let key = (Bundle.main.object(
            forInfoDictionaryKey: "TMDBApiKey"
        ) as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        precondition(
            !key.isEmpty && key != "YOUR_TMDB_API_KEY_HERE",
            """
            TMDB API Key is missing or not configured.

            To fix this:
            1. Copy Config/Debug.xcconfig.example → Config/Debug.xcconfig
            2. Replace YOUR_TMDB_API_KEY_HERE with your actual TMDB API key
            3. Rebuild the project

            Get your key at: https://developer.themoviedb.org/reference/getting-started
            """
        )

        return key
    }()

    static let tmdbBaseURL = "https://api.themoviedb.org/3"
    static let tmdbImageBaseURL = "https://image.tmdb.org/t/p"

    // MARK: - Calibration Catalog Configuration

    static let calibrationCatalogURL = calibrationCatalogURL(
        from: Bundle.main.object(
            forInfoDictionaryKey: "CalibrationCatalogURL"
        ) as? String
    )

    static func calibrationCatalogURL(from value: String?) -> URL? {
        guard let rawValue = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawValue.isEmpty,
              let url = URL(string: rawValue),
              url.scheme?.lowercased() == "https",
              url.host != nil,
              url.user == nil,
              url.password == nil
        else {
            return nil
        }
        return url
    }

    // MARK: - Image Sizes

    enum ImageSize: String {
        case posterSmall = "w185"
        case posterMedium = "w342"
        case posterLarge = "w500"
        case posterOriginal = "original"

        case backdropSmall = "w300"
        case backdropMedium = "w780"
        case backdropLarge = "w1280"

        case providerLogo = "w92"
    }

    // MARK: - Cache Configuration

    static let discoveryFeedCacheTTL: TimeInterval = 24 * 60 * 60 // 24 hours
    static let movieDetailCacheTTL: TimeInterval = 7 * 24 * 60 * 60 // 7 days
    static let searchCacheTTL: TimeInterval = 10 * 60 // 10 minutes

    // MARK: - Network Configuration

    static let defaultRequestTimeout: TimeInterval = 10
    static let uploadRequestTimeout: TimeInterval = 60

    // MARK: - UI Configuration

    static let searchDebounceDelay: TimeInterval = 0.3 // 300ms
    static let maxAIRecommendations = 5
    static let minAIRecommendations = 3
}
