import XCTest

/// Steps that the tests of several tools share.
extension XCTestCase {
    /// A toggle shows up as a button or as a switch, depending on the system.
    @MainActor
    func toggle(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[name]
        let tool = button.exists ? button : app.switches[name]
        scrollIntoSight(tool, in: app)
        return tool
    }

    /// With large text the tools stand in one row that scrolls, so a person swipes the row
    /// until the tool shows. This does the same.
    @MainActor
    func scrollIntoSight(_ tool: XCUIElement, in app: XCUIApplication) {
        let row = app.scrollViews.containing(NSPredicate(format: "label == %@", tool.label))
            .firstMatch
        for _ in 0..<4 where tool.exists && !tool.isHittable && row.exists {
            if tool.frame.minX > app.frame.midX {
                row.swipeLeft()
            } else {
                row.swipeRight()
            }
        }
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

    /// Opens a row of the Face tool from its menu.
    @MainActor
    func openFaceRow(_ name: String, in app: XCUIApplication) {
        let menu = app.buttons["Face part"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "The Face tool has its menu of rows.")
        menu.tap()
        let row = app.buttons[name]
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(name) is in the menu.")
        row.tap()
    }

    /// Opens the computer-made face in the editor, with no recent edits.
    @MainActor
    func openFace(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestFace"] + extraArguments
        app.launch()
        return app
    }
}
