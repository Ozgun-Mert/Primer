import XCTest

/// Auto, light and filters, tapped through like a person, with a computer-made photo.
final class AutoTests: XCTestCase {
    @MainActor
    func testAutoSwitchesOnAndOffWithOneTapEach() throws {
        let app = openEditor()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))
        let auto = toggle("Auto", in: app)

        auto.tap()
        XCTAssertTrue(waitUntilOn(auto, true), "One tap switches Auto on.")
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        attachScreenshot(of: app, named: "Auto on")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)

        auto.tap()
        XCTAssertTrue(waitUntilOn(auto, false), "A second tap switches Auto off.")
    }

    @MainActor
    func testLightSliderChangesThePhotoAsOneUndoStep() throws {
        let app = openEditor()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Light", in: app).tap()
        let brightness = app.sliders["Brightness"]
        XCTAssertTrue(brightness.waitForExistence(timeout: 10))
        XCTAssertTrue(app.sliders["Contrast"].exists)
        XCTAssertTrue(app.sliders["Warmth"].exists)
        XCTAssertTrue(app.sliders["Colour"].exists)
        brightness.adjust(toNormalizedSliderPosition: 0.75)

        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        attachScreenshot(of: app, named: "Light")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
        app.buttons["Undo"].tap()
        XCTAssertFalse(app.buttons["Undo"].isEnabled, "Moving a slider is one step for Undo.")
    }

    @MainActor
    func testLightWorksAtTheLargestTextSize() throws {
        let largestText = [
            "-UIPreferredContentSizeCategoryName",
            "UIContentSizeCategoryAccessibilityExtraExtraExtraLarge",
        ]
        let app = openEditor(extraArguments: largestText)
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Light", in: app).tap()
        XCTAssertTrue(app.sliders["Brightness"].waitForExistence(timeout: 10))

        attachScreenshot(of: app, named: "Light, largest text")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    @MainActor
    func testFilterHasAStrengthSlider() throws {
        let app = openEditor()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Filters", in: app).tap()
        let retro = app.buttons["Retro"]
        XCTAssertTrue(retro.waitForExistence(timeout: 10))
        retro.tap()

        XCTAssertTrue(retro.isSelected, "The chosen filter is marked.")
        let strength = app.sliders["Strength"]
        XCTAssertTrue(strength.waitForExistence(timeout: 5))
        strength.adjust(toNormalizedSliderPosition: 0.9)
        attachScreenshot(of: app, named: "Filters")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)

        app.buttons["None"].tap()
        XCTAssertFalse(
            strength.waitForExistence(timeout: 2), "Without a filter, there is no strength.")
    }

    @MainActor
    func openEditor(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestPicture"] + extraArguments
        app.launch()
        return app
    }

    /// A toggle shows up as a button or as a switch, depending on the system.
    @MainActor
    func toggle(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[name]
        return button.exists ? button : app.switches[name]
    }

    /// Waits until the photo shows the newest change, so the accessibility audit sees a screen
    /// that holds still. On a freshly started simulator, the first drawing can take minutes,
    /// because Core Image first prepares its drawing programs.
    @MainActor
    func waitUntilDrawn(_ app: XCUIApplication) {
        let spinner = app.activityIndicators["Drawing the photo"]
        let gone = NSPredicate(format: "exists == false")
        let result = XCTWaiter.wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: spinner)], timeout: 300)
        XCTAssertEqual(result, .completed, "The photo was still being drawn after 5 minutes.")
    }

    /// Waits until a toggle shows the wanted state, which it reports as its value.
    @MainActor
    func waitUntilOn(_ toggle: XCUIElement, _ wanted: Bool) -> Bool {
        let state = NSPredicate(format: "value == %@", wanted ? "1" : "0")
        let result = XCTWaiter.wait(
            for: [XCTNSPredicateExpectation(predicate: state, object: toggle)], timeout: 10)
        return result == .completed
    }
}
