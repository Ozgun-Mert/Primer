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
}
