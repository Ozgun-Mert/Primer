import XCTest

/// Taps through the editor like a person, with a computer-made photo.
final class EditorTests: XCTestCase {
    /// iOS's own name for its largest text size, as set under Accessibility, Larger Text.
    private let largestTextSize = "UIContentSizeCategoryAccessibilityExtraExtraExtraLarge"

    @MainActor
    func testEditorShowsThePhotoAndComparesWithTheOriginal() throws {
        let app = openEditor()

        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Close"].exists)
        XCTAssertTrue(app.buttons["Save"].exists)
        XCTAssertFalse(app.buttons["Undo"].isEnabled, "A new edit has nothing to undo.")
        XCTAssertFalse(app.buttons["Redo"].isEnabled, "A new edit has nothing to redo.")
        attachScreenshot(of: app, named: "Editor")
        try app.performAccessibilityAudit()

        compareButton(in: app).tap()
        XCTAssertTrue(app.images["The original photo"].waitForExistence(timeout: 5))
        compareButton(in: app).tap()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEditorWorksAtTheLargestTextSize() throws {
        let largestText = ["-UIPreferredContentSizeCategoryName", largestTextSize]
        let app = openEditor(extraArguments: largestText)

        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "Editor, largest text")
        try app.performAccessibilityAudit()
    }

    @MainActor
    func testCloseGoesBackToTheFirstScreen() {
        let app = openEditor()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 10))

        app.buttons["Close"].tap()

        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func openEditor(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestPicture"] + extraArguments
        app.launch()
        return app
    }

    /// The Compare toggle shows up as a button or as a switch, depending on the system.
    @MainActor
    private func compareButton(in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons["Compare"]
        return button.exists ? button : app.switches["Compare"]
    }
}
