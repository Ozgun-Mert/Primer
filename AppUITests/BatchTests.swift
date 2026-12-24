import XCTest

/// Many photos at once, with three computer-made photos, the last of which can't be opened.
final class BatchTests: XCTestCase {
    @MainActor
    func testBrokenPhotoIsNamedAndTheRestAreSaved() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestBatch"]
        app.launch()

        XCTAssertTrue(app.staticTexts["3 photos"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "Many photos")
        try auditAccessibility(of: app)

        app.buttons["Save all 3"].tap()
        XCTAssertTrue(app.staticTexts["Photos saved: 2"].waitForExistence(timeout: 120))
        XCTAssertTrue(
            app.staticTexts["Photo 3 couldn't be saved. Try it again on its own."].exists)
        attachScreenshot(of: app, named: "Many photos saved")
        try auditAccessibility(of: app)
    }

    @MainActor
    func testFirstPhotoEditGoesToAll() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestBatch"]
        app.launch()

        let edit = app.buttons["Edit the first photo"]
        XCTAssertTrue(edit.waitForExistence(timeout: 10))
        edit.tap()
        toggle("Filters", in: app).tap()
        let warm = app.buttons["Warm"]
        XCTAssertTrue(warm.waitForExistence(timeout: 10))
        warm.tap()
        app.buttons["Done"].tap()

        let adjust = app.buttons["Photo 2"]
        XCTAssertTrue(adjust.waitForExistence(timeout: 10))
        adjust.tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 30))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Adjusted"].waitForExistence(timeout: 10))
    }
}
