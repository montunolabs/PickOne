import XCTest

final class HomeCompositionInteractionTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testThreeEqualRowsAndRefreshFitWithoutScrolling() {
        XCUIDevice.shared.orientation = .portrait
        let app = launchComposition(poster: true)
        defer { cleanComposition(app) }

        XCTAssertTrue(app.buttons["home-recommendation-101"].waitForExistence(timeout: 15))
        let refresh = app.buttons["home-refresh"]
        XCTAssertTrue(refresh.isHittable)
        XCTAssertEqual(refresh.label, "Three more")
        XCTAssertGreaterThan(refresh.frame.width, 80, "The words must be visible, not only the icon")

        let rows = (0 ..< 3).map { app.otherElements["home-place-\($0)"] }
        XCTAssertTrue(rows.allSatisfy(\.exists))
        for pair in zip(rows, rows.dropFirst()) {
            XCTAssertLessThan(pair.0.frame.maxY, pair.1.frame.minY)
            XCTAssertEqual(pair.0.frame.height, pair.1.frame.height, accuracy: 1)
        }
        XCTAssertLessThanOrEqual(rows[2].frame.maxY, app.tabBars.firstMatch.frame.minY)
        for movieID in [101, 202, 303] {
            XCTAssertTrue(app.buttons["home-pick-\(movieID)"].isHittable)
            XCTAssertTrue(app.buttons["home-feedback-menu-\(movieID)"].isHittable)
        }
        let first = app.buttons["home-recommendation-101"]
        XCTAssertTrue(first.label.contains("An Extremely Long Movie Title That Wraps Across Several Lines"))
        XCTAssertTrue(first.label.contains("Netflix"))
        attachScreenshot(app, name: "Home three rows")

        let posterLink = app.buttons["home-poster-link-101"]
        XCTAssertEqual(
            posterLink.label,
            "Open movie details for An Extremely Long Movie Title That Wraps Across Several Lines"
        )
        posterLink.tap()
        XCTAssertTrue(app.navigationBars["Details"].waitForExistence(timeout: 15))
    }

    @MainActor
    func testOnlyALongSynopsisOffersToReadMore() {
        XCUIDevice.shared.orientation = .portrait
        let app = launchComposition()
        defer { cleanComposition(app) }
        let readMore = app.buttons["synopsis-read-more"]

        let long = app.buttons["home-poster-link-202"]
        XCTAssertTrue(long.waitForExistence(timeout: 15))
        long.tap()
        XCTAssertTrue(readMore.waitForExistence(timeout: 15))
        app.navigationBars["Details"].buttons.firstMatch.tap()

        let short = app.buttons["home-poster-link-101"]
        XCTAssertTrue(short.waitForExistence(timeout: 15))
        short.tap()
        XCTAssertTrue(app.staticTexts["Synopsis"].waitForExistence(timeout: 15))
        XCTAssertFalse(readMore.exists)
    }

    @MainActor
    func testTwoRecommendationsKeepTheRowSize() {
        XCUIDevice.shared.orientation = .portrait
        let app = launchComposition(twoCards: true)
        defer { cleanComposition(app) }

        let safe = app.otherElements["home-place-0"]
        let stretch = app.otherElements["home-place-1"]
        XCTAssertTrue(stretch.waitForExistence(timeout: 15))
        XCTAssertFalse(app.otherElements["home-place-2"].exists)
        XCTAssertEqual(safe.frame.height, stretch.frame.height, accuracy: 1)
    }

    @MainActor
    func testSeveralServicesStayAvailableToAccessibilityAndAfterPick() {
        XCUIDevice.shared.orientation = .portrait
        let app = launchComposition(providerCount: 4)
        defer { cleanComposition(app) }

        let recommendation = app.buttons["home-recommendation-101"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 15))
        for service in ["Netflix", "Amazon Prime Video", "Disney Plus", "HBO Max"] {
            XCTAssertTrue(recommendation.label.contains(service), recommendation.label)
        }
        let row = app.otherElements["home-place-0"]
        let height = row.frame.height
        app.buttons["home-pick-101"].tap()
        let watch = app.buttons["home-watch-menu-101"]
        XCTAssertTrue(watch.waitForExistence(timeout: 15))
        XCTAssertEqual(row.frame.height, height, accuracy: 1, "Picking must not resize the row")
        watch.tap()
        XCTAssertTrue(app.buttons["Watch on Netflix"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Watch on Disney Plus"].exists)
        attachScreenshot(app, name: "Home watch menu")
    }

    @MainActor
    func testMaximumDynamicTypeKeepsLastActionsReachable() {
        XCUIDevice.shared.orientation = .portrait
        let app = launchComposition(maximumDynamicType: true)
        defer { cleanComposition(app) }

        let lastPick = app.buttons["home-pick-303"]
        let lastMenu = app.buttons["home-feedback-menu-303"]
        XCTAssertTrue(lastPick.waitForExistence(timeout: 15))
        for _ in 0 ..< 12 where !lastMenu.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(lastMenu.isHittable)
        for _ in 0 ..< 12 where !lastPick.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(lastPick.isHittable)
        XCTAssertTrue(app.buttons["home-refresh"].isHittable)
        attachScreenshot(app, name: "Home composition maximum text")
    }

    @MainActor
    func testReferenceCompositionInEnglishAndSpanish() {
        XCUIDevice.shared.orientation = .portrait
        for (language, locale, title) in [
            ("en", "en_US", "Arrival"),
            ("es", "es_ES", "La llegada"),
        ] {
            let app = launchComposition(
                poster: true,
                providerCount: 2,
                referenceCopy: true,
                language: language,
                locale: locale
            )
            let safe = app.buttons["home-recommendation-101"]
            XCTAssertTrue(safe.waitForExistence(timeout: 15))
            XCTAssertTrue(safe.label.contains(title))
            XCTAssertTrue(app.otherElements["home-place-2"].exists)
            XCTAssertLessThanOrEqual(
                app.otherElements["home-place-2"].frame.maxY, app.tabBars.firstMatch.frame.minY
            )
            attachScreenshot(app, name: "Home reference \(language)")
            cleanComposition(app)
        }
    }

    @MainActor
    func testMoodTakesTheTitleAndOneTapRemovesIt() {
        XCUIDevice.shared.orientation = .portrait
        let app = launchComposition(poster: true, language: "es", locale: "es_ES")
        defer { cleanComposition(app) }

        let title = app.buttons["home-mood-menu"]
        XCTAssertTrue(app.buttons["home-recommendation-101"].waitForExistence(timeout: 15))
        XCTAssertEqual(title.label, "Esta noche")
        XCTAssertFalse(app.buttons["home-mood-clear"].exists)
        let rowHeight = app.otherElements["home-place-0"].frame.height
        attachScreenshot(app, name: "Home without a mood")

        title.tap()
        let scary = app.buttons["De miedo"]
        XCTAssertTrue(scary.waitForExistence(timeout: 15))
        for option in [
            "Cualquier cosa", "Para reír", "Con tensión", "De acción", "De amor", "De estreno",
            "Corta · menos de 100 min",
        ] {
            XCTAssertTrue(app.buttons[option].exists, option)
        }
        XCTAssertTrue(app.staticTexts["¿Qué te apetece?"].exists)
        attachScreenshot(app, name: "Home mood menu")
        app.buttons["Con tensión"].tap()

        let clear = app.buttons["home-mood-clear"]
        XCTAssertTrue(clear.waitForExistence(timeout: 15))
        XCTAssertEqual(title.label, "Con tensión")
        XCTAssertTrue(app.buttons["home-refresh"].isHittable)
        XCTAssertLessThan(clear.frame.maxX, app.buttons["home-refresh"].frame.minX)
        XCTAssertEqual(app.otherElements["home-place-0"].frame.height, rowHeight, accuracy: 1)
        attachScreenshot(app, name: "Home with a mood")

        clear.tap()
        XCTAssertTrue(clear.waitForNonExistence(timeout: 15))
        XCTAssertEqual(title.label, "Esta noche")
    }

    @MainActor
    private func launchComposition(
        maximumDynamicType: Bool = false,
        poster: Bool = false,
        twoCards: Bool = false,
        providerCount: Int = 1,
        referenceCopy: Bool = false,
        language: String = "en",
        locale: String = "en_US"
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing", "-ui-testing-home-recovery", "-ui-testing-home-recovery-reset",
            "-ui-testing-home-composition", "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
        ]
        if maximumDynamicType {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        if poster {
            app.launchArguments.append("-ui-testing-home-poster")
        }
        if twoCards {
            app.launchArguments.append("-ui-testing-home-two-cards")
        }
        if providerCount == 2 {
            app.launchArguments.append("-ui-testing-home-two-providers")
        } else if providerCount == 4 {
            app.launchArguments.append("-ui-testing-home-four-providers")
        }
        if referenceCopy {
            app.launchArguments.append("-ui-testing-home-reference-copy")
        }
        app.launch()
        return app
    }

    @MainActor
    private func cleanComposition(_ app: XCUIApplication) {
        app.terminate()
        let cleanup = XCUIApplication()
        cleanup.launchArguments = ["-ui-testing", "-ui-testing-home-recovery", "-ui-testing-home-recovery-cleanup"]
        cleanup.launch()
        cleanup.terminate()
    }

    @MainActor
    private func attachScreenshot(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
