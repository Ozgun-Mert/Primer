import XCTest

/// Checks that a closed edit shows on the first screen, can be continued, and can be deleted.
final class RecentEditsTests: XCTestCase {
    @MainActor
    func testClosedEditCanBeContinuedAndDeleted() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestPicture"]
        app.launch()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 10))
        app.buttons["Close"].tap()

        // The button's name also holds the time of the edit, so only its start is fixed.
        let startsWithContinue = NSPredicate(format: "label BEGINSWITH 'Continue editing'")
        let continueButton = app.buttons.matching(startsWithContinue).firstMatch
        XCTAssertTrue(app.staticTexts["Recent edits"].waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "First screen with a recent edit")
        try app.performAccessibilityAudit()

        continueButton.tap()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))
        app.buttons["Close"].tap()

        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 5))
        app.buttons["Delete"].tap()
        let confirm = app.buttons["Delete edit"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.staticTexts["Recent edits"].waitForNonExistence(timeout: 5))
    }
}
