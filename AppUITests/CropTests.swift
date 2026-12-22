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

        let frame = app.descendants(matching: .any)["Crop frame"]
        XCTAssertTrue(frame.waitForExistence(timeout: 10), "The crop frame is on screen.")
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
    func testLargePrintWarnsThatItWouldLookBlurry() throws {
        let app = openEditor()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))
        toggle("Crop", in: app).tap()
        XCTAssertTrue(app.buttons["Print"].waitForExistence(timeout: 10))
        app.buttons["Print"].tap()
        let warning = app.staticTexts["This print would look blurry. Choose a smaller size."]

        // The test photo is 1,200 pixels wide: enough for 10 × 15 cm, too few for 20 × 30 cm.
        app.buttons["10 × 15 cm"].tap()
        XCTAssertTrue(app.buttons["10 × 15 cm"].isSelected)
        XCTAssertFalse(warning.exists)
        app.buttons["20 × 30 cm"].tap()

        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "Crop, blurry print")
        try auditAccessibility(of: app)
    }

    @MainActor
    func testWallpaperHasTheScreensShape() throws {
        let app = openEditor()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))
        toggle("Crop", in: app).tap()
        XCTAssertTrue(app.buttons["Wallpaper"].waitForExistence(timeout: 10))

        app.buttons["Wallpaper"].tap()
        app.buttons["This screen"].tap()

        XCTAssertTrue(app.buttons["This screen"].isSelected)
        attachScreenshot(of: app, named: "Crop, wallpaper")
    }

    @MainActor
    func testIDPhotoTakesThreeTapsAndExplainsWhatIsMissing() throws {
        let app = openEditor()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Crop", in: app).tap()
        XCTAssertTrue(app.buttons["ID photo"].waitForExistence(timeout: 10))
        app.buttons["ID photo"].tap()
        app.buttons["UK passport"].tap()

        // The test photo shows no one, so Primer says what kind of photo works.
        let noFace = app.staticTexts["Primer can't find a face. Use a photo that faces the camera."]
        XCTAssertTrue(noFace.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["UK passport"].isSelected)
        attachScreenshot(of: app, named: "Crop, ID photo")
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
