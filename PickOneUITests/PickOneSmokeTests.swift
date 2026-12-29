import UIKit
import XCTest

final class PickOneSmokeTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testMilestone7EndToEndFlow() {
        let app = launchReadyApp()

        let tabs = ["Home", "Search", "Discover", "Watchlist", "Settings"]

        for tab in tabs {
            let button = app.tabBars.buttons[tab]
            XCTAssertTrue(button.waitForExistence(timeout: 15), "\(tab) tab is missing")
            button.tap()
            XCTAssertTrue(button.isSelected, "\(tab) tab did not become selected")
        }

        XCTAssertFalse(app.tabBars.buttons["Ask"].exists, "Ask should not be exposed as a tab")

        verifyHomeQuickFeedback(in: app)
        verifyFeedbackSurfaces(in: app)
        verifyAttribution(in: app)
        verifyRecalibration(in: app)
    }

    @MainActor
    func testSearchKeepsDetailAndResultsAcrossTabs() {
        let app = launchReadyApp()
        app.tabBars.buttons["Search"].tap()
        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 15))
        searchField.tap()
        searchField.typeText("Replacement")

        let result = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", "Replacement Movie")
        ).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 15))
        result.tap()
        XCTAssertTrue(app.navigationBars["Details"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Replacement Movie"].waitForExistence(timeout: 15))

        app.tabBars.buttons["Watchlist"].tap()
        XCTAssertTrue(app.navigationBars["Watchlist"].waitForExistence(timeout: 15))
        app.tabBars.buttons["Search"].tap()
        XCTAssertTrue(
            app.staticTexts["Replacement Movie"].waitForExistence(timeout: 15),
            "Movie Detail did not survive a tab change"
        )

        app.navigationBars["Details"].buttons["Search"].tap()
        XCTAssertTrue(
            result.waitForExistence(timeout: 15),
            "Search results were lost after returning from Movie Detail"
        )
    }

    @MainActor
    func testSimilarMovieOpensItsDetailAndReturns() {
        let app = launchReadyApp()
        let recommendation = app.buttons["home-recommendation-101"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 15))
        recommendation.tap()

        let similar = app.buttons["similar-movie-202"]
        XCTAssertTrue(app.staticTexts["Tonight's Movie"].waitForExistence(timeout: 15))
        for _ in 0 ..< 6 where !similar.isHittable {
            app.swipeUp()
        }
        similar.tap()
        XCTAssertTrue(app.staticTexts["Replacement Movie"].waitForExistence(timeout: 15))

        app.navigationBars["Details"].buttons["Details"].tap()
        XCTAssertTrue(similar.waitForExistence(timeout: 15))
    }

    @MainActor
    func testRatingFromDiscoverReachesMyMovies() {
        let app = launchReadyApp()
        app.tabBars.buttons["Discover"].tap()
        let rate = app.buttons["Rate Replacement Movie"]
        XCTAssertTrue(rate.waitForExistence(timeout: 15))
        rate.tap()
        let reaction = app.buttons["quick-rating-likeIt"]
        XCTAssertTrue(reaction.waitForExistence(timeout: 15))
        reaction.tap()
        XCTAssertTrue(reaction.waitForNonExistence(timeout: 15), "A saved rating closes the sheet")
        XCTAssertEqual(rate.value as? String, "Like it")
        XCTAssertFalse(app.navigationBars["Details"].exists)

        app.tabBars.buttons["Settings"].tap()
        tapButton("My movies", in: app)
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "my-movies-row-"))
            .matching(NSPredicate(format: "label CONTAINS %@", "Replacement Movie")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        tapButton("Rated", in: app)
        XCTAssertTrue(row.exists)
        tapButton("Dismissed", in: app)
        XCTAssertTrue(row.waitForNonExistence(timeout: 15))
    }

    @MainActor
    func testDiscoverKeepsMovieDetailAcrossTabs() {
        let app = launchReadyApp()
        app.tabBars.buttons["Discover"].tap()
        XCTAssertTrue(app.navigationBars["Discover"].waitForExistence(timeout: 15))
        let movie = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", "Replacement Movie")
        ).firstMatch
        XCTAssertTrue(movie.waitForExistence(timeout: 15))
        movie.tap()
        XCTAssertTrue(app.navigationBars["Details"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Replacement Movie"].waitForExistence(timeout: 15))

        app.tabBars.buttons["Watchlist"].tap()
        XCTAssertTrue(app.navigationBars["Watchlist"].waitForExistence(timeout: 15))
        app.tabBars.buttons["Discover"].tap()
        XCTAssertTrue(
            app.staticTexts["Replacement Movie"].waitForExistence(timeout: 15),
            "Movie Detail did not survive a tab change"
        )
    }

    @MainActor
    func testHomeQuickFeedbackFailureCanRetryAtAccessibilityTextSize() {
        let app = launchReadyApp(extraArguments: [
            "-ui-testing-home-feedback-fails-once",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        let recommendation = app.buttons["home-recommendation-101"]
        let feedbackMenu = app.buttons["More options for Tonight's Movie"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 15))
        XCTAssertTrue(feedbackMenu.waitForExistence(timeout: 15))
        XCTAssertTrue(feedbackMenu.isHittable)

        feedbackMenu.tap()
        XCTAssertFalse(app.navigationBars["Details"].exists)
        tapButton("Not interested", in: app)

        let alert = app.alerts["Couldn't save feedback"]
        XCTAssertTrue(alert.waitForExistence(timeout: 15))
        XCTAssertTrue(alert.staticTexts["Your feedback wasn't saved. Please try again."].exists)
        XCTAssertTrue(alert.buttons["Try again"].exists)
        XCTAssertTrue(alert.buttons["Cancel"].exists)
        XCTAssertTrue(recommendation.exists, "A failed write must preserve the card")

        alert.buttons["Try again"].tap()
        XCTAssertTrue(recommendation.waitForNonExistence(timeout: 15))
        XCTAssertTrue(app.buttons["home-recommendation-202"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.navigationBars["Details"].exists)
    }

    @MainActor
    func testHomeRecoveryUpgradeQuickFeedbackAndRelaunchJourney() {
        let app = launchHomeRecoveryApp(resetting: true)
        defer { cleanHomeRecoveryScenario(runningApp: app) }

        XCTAssertTrue(app.buttons["home-recommendation-101"].waitForExistence(timeout: 15))
        verifyHomeRecoveryPreservedSurfaces(in: app)

        app.tabBars.buttons["Home"].tap()
        let feedbackMenu = app.buttons["More options for Tonight's Movie"]
        XCTAssertTrue(feedbackMenu.waitForExistence(timeout: 15))
        feedbackMenu.tap()
        tapButton("Already watched", in: app)
        XCTAssertTrue(
            app.buttons["home-recommendation-202"].waitForExistence(timeout: 15)
        )
        XCTAssertFalse(app.navigationBars["Details"].exists)

        app.tabBars.buttons["Settings"].tap()
        tapButton("My movies", in: app)
        XCTAssertTrue(app.buttons["my-movies-row-101"].waitForExistence(timeout: 15))

        app.terminate()
        let relaunched = launchHomeRecoveryApp(resetting: false)

        XCTAssertTrue(
            relaunched.buttons["home-recommendation-202"].waitForExistence(timeout: 15)
        )
        XCTAssertFalse(relaunched.buttons["home-recommendation-101"].exists)
        verifyHomeRecoveryPreservedSurfaces(in: relaunched)
        relaunched.tabBars.buttons["Settings"].tap()
        tapButton("My movies", in: relaunched)
        XCTAssertTrue(
            relaunched.buttons["my-movies-row-101"].waitForExistence(timeout: 15)
        )
        relaunched.terminate()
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
    private func launchReadyApp(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchArguments.append("-ui-testing")
        app.launchArguments.append("-ui-testing-reset-viewer-profile")
        app.launchArguments.append(contentsOf: extraArguments)
        app.launch()

        XCTAssertTrue(app.staticTexts["Where do you watch movies?"].waitForExistence(timeout: 15))
        tapButton("Netflix", in: app)
        tapButton("Continue", in: app)

        for _ in 0 ..< 8 {
            tapButton("Love it", in: app)
        }
        // A tap is lost while the calibration sheet is still closing.
        let tabsAreReachable = expectation(
            for: NSPredicate(format: "isHittable == true"),
            evaluatedWith: app.tabBars.buttons["Discover"]
        )
        wait(for: [tabsAreReachable], timeout: 15)
        return app
    }

    @MainActor
    private func launchHomeRecoveryApp(resetting: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing", "-ui-testing-home-recovery",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ]
        if resetting {
            app.launchArguments.append("-ui-testing-home-recovery-reset")
        }
        app.launch()
        return app
    }

    @MainActor
    private func cleanHomeRecoveryScenario(runningApp: XCUIApplication) {
        runningApp.terminate()
        let cleanup = XCUIApplication()
        cleanup.launchArguments = [
            "-ui-testing",
            "-ui-testing-home-recovery",
            "-ui-testing-home-recovery-cleanup",
        ]
        cleanup.launch()
        cleanup.terminate()
    }

    @MainActor
    private func verifyHomeRecoveryPreservedSurfaces(in app: XCUIApplication) {
        app.tabBars.buttons["Watchlist"].tap()
        XCTAssertTrue(app.buttons["watchlist-row-303"].waitForExistence(timeout: 15))

        app.tabBars.buttons["Search"].tap()
        XCTAssertTrue(app.staticTexts["Sanitized Query"].waitForExistence(timeout: 15))
    }

    @MainActor
    private func verifyHomeQuickFeedback(in app: XCUIApplication) {
        app.tabBars.buttons["Home"].tap()
        let recommendation = app.buttons["home-recommendation-101"]
        let feedbackMenu = app.buttons["More options for Tonight's Movie"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 15))
        XCTAssertTrue(feedbackMenu.waitForExistence(timeout: 15))

        feedbackMenu.tap()
        XCTAssertFalse(app.navigationBars["Details"].exists)
        for action in [
            "Love it",
            "Like it",
            "It was okay",
            "Didn't like it",
            "Already watched",
            "Not interested",
        ] {
            XCTAssertTrue(app.buttons[action].waitForExistence(timeout: 15), "\(action) is missing")
        }

        tapButton("Already watched", in: app)
        XCTAssertTrue(recommendation.waitForNonExistence(timeout: 15))
        XCTAssertTrue(app.buttons["home-recommendation-202"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.navigationBars["Details"].exists)
    }

    @MainActor
    private func verifyFeedbackSurfaces(in app: XCUIApplication) {
        app.tabBars.buttons["Home"].tap()
        let recommendation = app.buttons["home-recommendation-202"]
        XCTAssertTrue(
            recommendation.waitForExistence(timeout: 15),
            "Home recommendation did not load"
        )
        recommendation.tap()
        XCTAssertTrue(app.navigationBars["Details"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Replacement Movie"].waitForExistence(timeout: 15))
        XCTAssertTrue(
            app.otherElements["movie-feedback-section"].waitForExistence(timeout: 15)
        )
        rate("Love it", in: app)
        rate("Mark unwatched", in: app)
        rate("Not interested", in: app)
        tapButton("Add to Watchlist", in: app)
        XCTAssertTrue(
            app.buttons["Remove from Watchlist"].waitForExistence(timeout: 15)
        )
        XCTAssertEqual(app.buttons["movie-feedback-rate"].label, "Have you seen it?")

        app.navigationBars["Details"].buttons["Tonight"].tap()
        XCTAssertTrue(app.buttons["home-recommendation-101"].waitForExistence(timeout: 15))
        app.tabBars.buttons["Watchlist"].tap()
        let watchlistRow = app.buttons["watchlist-row-202"]
        XCTAssertTrue(watchlistRow.waitForExistence(timeout: 15))
        watchlistRow.tap()
        XCTAssertTrue(app.navigationBars["Details"].waitForExistence(timeout: 15))
        rate("Mark watched", in: app)
        app.navigationBars["Details"].buttons["Watchlist"].tap()
        XCTAssertTrue(watchlistRow.waitForNonExistence(timeout: 15))

        app.tabBars.buttons["Settings"].tap()
        tapButton("My movies", in: app)
        XCTAssertTrue(app.navigationBars["My movies"].waitForExistence(timeout: 15))
        let myMoviesRow = app.buttons["my-movies-row-202"]
        XCTAssertTrue(myMoviesRow.waitForExistence(timeout: 15))
        myMoviesRow.tap()
        XCTAssertTrue(app.navigationBars["Details"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Replacement Movie"].waitForExistence(timeout: 15))
        rate("Love it", in: app)
        app.navigationBars["Details"].buttons["My movies"].tap()
        XCTAssertTrue(
            waitUntilLabel(
                myMoviesRow,
                equals: "Replacement Movie, Love it",
                timeout: 15
            )
        )
        myMoviesRow.tap()
        rate("Mark unwatched", in: app)
        app.navigationBars["Details"].buttons["My movies"].tap()
        XCTAssertTrue(myMoviesRow.waitForNonExistence(timeout: 15))
        app.navigationBars["My movies"].buttons["Settings"].tap()
    }

    /// Rates from the panel, which closes once the answer is saved.
    @MainActor
    private func rate(_ answer: String, in app: XCUIApplication) {
        let openPanel = app.buttons["movie-feedback-rate"]
        XCTAssertTrue(openPanel.waitForExistence(timeout: 15))
        XCTAssertTrue(waitUntilEnabled(openPanel, timeout: 15))
        openPanel.tap()
        tapButton(answer, in: app)
        XCTAssertTrue(app.buttons["movie-feedback-watched"].waitForNonExistence(timeout: 15))
    }

    @MainActor
    private func verifyAttribution(in app: XCUIApplication) {
        app.buttons["About"].tap()
        XCTAssertTrue(app.navigationBars["About"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.images["The Movie Database"].exists)
        XCTAssertTrue(
            app.staticTexts[
                "This product uses the TMDB API but is not endorsed or certified by TMDB."
            ].exists
        )
        XCTAssertTrue(
            app.staticTexts[
                "Streaming availability data is provided by JustWatch."
            ].exists
        )
        app.navigationBars["About"].buttons["Settings"].tap()
    }

    @MainActor
    private func verifyRecalibration(in app: XCUIApplication) {
        tapButton("Repeat calibration", in: app)
        XCTAssertTrue(app.navigationBars["Repeat calibration"].waitForExistence(timeout: 15))
        tapButton("Close", in: app)
        XCTAssertTrue(app.buttons["Continue calibration"].waitForExistence(timeout: 15))
        tapButton("Continue calibration", in: app)
        for _ in 0 ..< 8 {
            tapButton("Love it", in: app)
        }
        XCTAssertTrue(app.buttons["Repeat calibration"].waitForExistence(timeout: 15))
    }

    @MainActor
    private func tapButton(
        _ label: String,
        in app: XCUIApplication
    ) {
        let button = app.buttons[label]
        for _ in 0 ..< 6 where !button.exists {
            app.swipeUp()
        }
        XCTAssertTrue(button.waitForExistence(timeout: 15), "\(label) is missing")
        XCTAssertTrue(
            waitUntilEnabled(button, timeout: 15),
            "\(label) did not become enabled"
        )
        for _ in 0 ..< 4 where !button.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(button.isHittable, "\(label) is not hittable")
        button.tap()
    }

    private func waitUntilEnabled(
        _ element: XCUIElement,
        timeout: TimeInterval
    ) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "enabled == true"),
            object: element
        )
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }

    private func waitUntilLabel(
        _ element: XCUIElement,
        equals label: String,
        timeout: TimeInterval
    ) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", label),
            object: element
        )
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }
}
