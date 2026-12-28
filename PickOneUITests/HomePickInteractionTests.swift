import XCTest

final class HomePickInteractionTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPickAndCancelInEnglish() {
        verifyPick(language: "en", pickPrefix: "Pick ", pickedPrefix: "Picked: ")
    }

    @MainActor
    func testPickAndCancelInSpanishAtAccessibilitySize() {
        verifyPick(language: "es", pickPrefix: "Elegir ", pickedPrefix: "Elegida: ")
    }

    @MainActor
    func testFailedCancellationShowsOnlyOneCardRetry() {
        verifyPick(
            language: "en",
            pickPrefix: "Pick ",
            pickedPrefix: "Picked: ",
            failsCancellation: true
        )
    }

    @MainActor
    func testReplacementStaysInPlaceAndIsMarkedAsNew() {
        let app = launchHomeForTransitionEvidence(extraArguments: [])
        defer { cleanHomeScenario(app) }
        let menu = app.buttons["home-feedback-menu-101"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["home-recommendation-101"].label.contains("New"))
        let original = app.otherElements["home-place-0"].frame

        menu.tap()
        app.buttons["Not interested"].tap()
        let replacement = app.buttons["home-recommendation-202"]
        XCTAssertTrue(replacement.waitForExistence(timeout: 15))
        XCTAssertTrue(replacement.label.contains("New · Safe Choice"), replacement.label)
        let slot = app.otherElements["home-focus-target-place-0"]
        XCTAssertTrue(slot.waitForExistence(timeout: 5))
        XCTAssertEqual(slot.frame.minY, original.minY, accuracy: 1)
        XCTAssertEqual(slot.frame.height, original.height, accuracy: 1)
        XCTAssertFalse(app.staticTexts["Recommendations updated."].exists)
    }

    @MainActor
    func testFeedbackReplacementRestoresAccessibilityFocusToRoleSlot() {
        let app = launchHomeForTransitionEvidence(extraArguments: ["-ui-testing-home-reduced-accessibility"])
        defer { cleanHomeScenario(app) }
        let menu = app.buttons["home-feedback-menu-101"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        menu.tap()
        app.buttons["Already watched"].tap()
        XCTAssertTrue(app.buttons["home-recommendation-202"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["home-recommendation-101"].exists)
        XCTAssertTrue(app.otherElements["home-focus-target-place-0"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func launchHomeForTransitionEvidence(extraArguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing", "-ui-testing-home-recovery", "-ui-testing-home-recovery-reset",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ] + extraArguments
        app.launch()
        return app
    }

    @MainActor
    private func cleanHomeScenario(_ app: XCUIApplication) {
        app.terminate()
        let cleanup = XCUIApplication()
        cleanup.launchArguments = ["-ui-testing", "-ui-testing-home-recovery", "-ui-testing-home-recovery-cleanup"]
        cleanup.launch()
        cleanup.terminate()
    }

    @MainActor
    private func verifyPick(
        language: String,
        pickPrefix: String,
        pickedPrefix: String,
        failsCancellation: Bool = false
    ) {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing", "-ui-testing-home-recovery", "-ui-testing-home-recovery-reset",
            "-AppleLanguages", "(\(language))", "-AppleLocale", "\(language)_ES",
        ]
        if language == "es" {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        if failsCancellation { app.launchArguments += ["-ui-testing-pick-cancel-fails-once"] }
        app.launch()
        defer {
            app.terminate()
            let cleanup = XCUIApplication()
            cleanup.launchArguments = ["-ui-testing", "-ui-testing-home-recovery", "-ui-testing-home-recovery-cleanup"]
            cleanup.launch()
            cleanup.terminate()
        }
        let pick = app.buttons["home-pick-101"]
        XCTAssertTrue(pick.waitForExistence(timeout: 15))
        for _ in 0 ..< 6 where !pick.isHittable {
            app.swipeUp()
        }
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Home Pick \(language)"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertTrue(pick.isHittable)
        XCTAssertGreaterThanOrEqual(pick.frame.width, 44)
        XCTAssertGreaterThanOrEqual(pick.frame.height, 44)
        XCTAssertTrue(pick.label.hasPrefix(pickPrefix))
        let movieTitle = String(pick.label.dropFirst(pickPrefix.count))
        XCTAssertFalse(movieTitle.isEmpty)
        let label = pickPrefix + movieTitle
        let pickedLabel = pickedPrefix + movieTitle
        let originalFrame = pick.frame
        pick.tap()
        let picked = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", pickedLabel), object: pick)
        XCTAssertEqual(XCTWaiter.wait(for: [picked], timeout: 15), .completed)
        XCTAssertEqual(pick.label, pickedLabel)
        XCTAssertEqual(
            pick.frame.minY,
            originalFrame.minY,
            accuracy: 1,
            "Picking must not move the selected control"
        )
        XCTAssertTrue(app.buttons["home-recommendation-101"].exists, "Pick must preserve the recommendation")
        let watch = app.buttons["home-watch-8-101"]
        XCTAssertTrue(watch.waitForExistence(timeout: 5), "A chosen movie offers the service that includes it")
        XCTAssertEqual(watch.label, language == "es" ? "Ver en Netflix" : "Watch on Netflix")
        XCTAssertFalse(app.buttons["home-feedback-menu-101"].exists)
        app.terminate()
        app.launchArguments.removeAll { $0 == "-ui-testing-home-recovery-reset" }
        app.launch()
        XCTAssertTrue(pick.waitForExistence(timeout: 15))
        let restored = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", pickedLabel),
            object: pick
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [restored], timeout: 15),
            .completed,
            "Relaunch must restore the selected card"
        )
        XCTAssertFalse(app.buttons["home-cancel-pick"].exists, "Cancellation belongs on the selected card")
        for _ in 0 ..< 6 where !pick.isHittable {
            app.swipeUp()
        }
        let beforeCancellationFrame = pick.frame
        pick.tap()
        if failsCancellation {
            verifyFailedCancellation(app: app, pick: pick, pickedLabel: pickedLabel)
        }
        let cleared = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: pick)
        XCTAssertEqual(XCTWaiter.wait(for: [cleared], timeout: 15), .completed)
        XCTAssertEqual(pick.label, label)
        XCTAssertEqual(
            pick.frame.minY,
            beforeCancellationFrame.minY,
            accuracy: 1,
            "Durable cancellation must not shift the card"
        )
        XCTAssertTrue(app.buttons["home-feedback-menu-101"].waitForExistence(timeout: 5))
        XCTAssertFalse(watch.exists)
    }

    @MainActor
    private func verifyFailedCancellation(
        app: XCUIApplication, pick: XCUIElement, pickedLabel: String
    ) {
        let retry = app.buttons["home-pick-retry-101"]
        XCTAssertTrue(retry.waitForExistence(timeout: 15))
        XCTAssertEqual(pick.label, pickedLabel, "Failed cancellation must preserve the committed choice")
        XCTAssertTrue(retry.label.hasPrefix("Retry cancelling your choice of "))
        XCTAssertEqual(app.buttons.matching(identifier: "home-pick-retry-101").count, 1)
        XCTAssertTrue(
            app.buttons["home-recommendation-101"].label
                .contains("Your choice couldn't be cancelled. Please try again.")
        )
        for _ in 0 ..< 6 where !retry.isHittable {
            app.swipeUp()
        }
        retry.tap()
    }
}
