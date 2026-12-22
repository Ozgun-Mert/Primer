import XCTest

/// Smart crop, tapped through like a person, with a computer-made photo that shows no one.
final class CropTests: XCTestCase {
    @MainActor
    func testCentredStoryTakesTwoTaps() throws {
        let app = openEditor()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Crop", in: app).tap()
        let story = app.buttons["Story"]
        XCTAssertTrue(story.waitForExistence(timeout: 10))
        story.tap()

        let frame = app.otherElements["Crop frame"]
        XCTAssertTrue(frame.waitForExistence(timeout: 10))
        let chosen = NSPredicate(format: "value == 'Story'")
        expectation(for: chosen, evaluatedWith: frame)
        waitForExpectations(timeout: 10)
        XCTAssertTrue(story.isSelected, "The chosen shape is marked.")
        XCTAssertTrue(app.buttons["Undo"].isEnabled, "The crop can be undone.")
        attachScreenshot(of: app, named: "Crop, story")
        try auditAccessibility(of: app)

        toggle("Crop", in: app).tap()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "Cropped to a story")
    }

    @MainActor
    func testCropWorksAtTheLargestTextSize() throws {
        let largestText = [
            "-UIPreferredContentSizeCategoryName",
            "UIContentSizeCategoryAccessibilityExtraExtraExtraLarge",
        ]
        let app = openEditor(extraArguments: largestText)
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Crop", in: app).tap()
        XCTAssertTrue(app.buttons["Post"].waitForExistence(timeout: 10))
        app.buttons["Post"].tap()

        attachScreenshot(of: app, named: "Crop, largest text")
        try auditAccessibility(of: app)
    }

    @MainActor
    private func openEditor(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestPicture"] + extraArguments
        app.launch()
        return app
    }

    /// A toggle shows up as a button or as a switch, depending on the system.
    @MainActor
    private func toggle(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[name]
        return button.exists ? button : app.switches[name]
    }
}
