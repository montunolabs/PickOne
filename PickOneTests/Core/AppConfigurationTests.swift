import Foundation
@testable import PickOne
import Testing
import UIKit

@Suite("App configuration tests")
struct AppConfigurationTests {
    @Test("the hosted unit-test process is detected")
    func detectsHostedUnitTestProcess() {
        #expect(AppConfiguration.isUnitTesting)
    }

    @Test("unit-test detection depends only on the XCTest configuration")
    func detectsUnitTestConfiguration() {
        #expect(AppConfiguration.detectsUnitTestHost(in: [
            "XCTestConfigurationFilePath": "/tmp/PickOneTests.xctestconfiguration",
        ]))
        #expect(!AppConfiguration.detectsUnitTestHost(in: [:]))
    }

    @Test("the name inside the app matches the one under the icon")
    func displayNameMatchesTheHomeScreen() {
        let homeScreenName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        #expect(homeScreenName == AppConfiguration.displayName)
    }

    @Test("the launch screen artwork is in the app bundle")
    func launchScreenArtworkExists() throws {
        let launchScreen = try #require(
            Bundle.main.object(forInfoDictionaryKey: "UILaunchScreen") as? [String: Any]
        )
        let image = try #require(launchScreen["UIImageName"] as? String)
        let color = try #require(launchScreen["UIColorName"] as? String)
        #expect(UIImage(named: image)?.size == CGSize(width: 264, height: 165))
        #expect(UIColor(named: color) != nil)
    }
}
