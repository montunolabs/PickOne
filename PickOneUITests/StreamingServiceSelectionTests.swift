import XCTest

final class StreamingServiceSelectionTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFindingAServiceOutsideTheBestKnownOnes() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing", "-ui-testing-reset-viewer-profile",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ]
        app.launch()

        XCTAssertTrue(app.buttons["streaming-service-8"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["Continue"].isEnabled)
        XCTAssertFalse(app.buttons["streaming-service-11"].exists)
        app.buttons["all-streaming-services"].tap()

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 15))
        search.tap()
        search.typeText("mubi")
        XCTAssertTrue(app.buttons["streaming-service-8"].waitForNonExistence(timeout: 15))
        app.buttons["streaming-service-11"].tap()
        XCTAssertTrue(app.buttons["streaming-service-11"].wait(for: \.isSelected, toEqual: true, timeout: 15))
        app.terminate()

        app.launchArguments.removeAll { $0 == "-ui-testing-reset-viewer-profile" }
        app.launch()
        XCTAssertTrue(app.buttons["streaming-service-8"].waitForExistence(timeout: 15))
    }

    @MainActor
    func testChoosingAnotherCountry() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing", "-ui-testing-reset-viewer-profile",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ]
        app.launch()

        let country = app.buttons["viewing-region"]
        XCTAssertTrue(country.waitForExistence(timeout: 15))
        XCTAssertEqual(country.value as? String, "Spain")
        XCTAssertTrue(app.buttons["streaming-service-8"].waitForExistence(timeout: 15))
        app.buttons["streaming-service-8"].tap()
        XCTAssertTrue(app.buttons["Continue"].wait(for: \.isEnabled, toEqual: true, timeout: 15))
        country.tap()

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 15))
        search.tap()
        search.typeText("mexico")
        app.buttons["region-MX"].tap()

        XCTAssertTrue(country.wait(for: \.stringValue, toEqual: "Mexico", timeout: 15))
        XCTAssertFalse(app.buttons["Continue"].isEnabled, "services belong to one country")
    }
}

private extension XCUIElement {
    var stringValue: String? {
        value as? String
    }
}
