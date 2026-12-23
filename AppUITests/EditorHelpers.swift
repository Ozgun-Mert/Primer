import XCTest

/// Steps that the tests of several tools share.
extension XCTestCase {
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

    /// Swipes a row that pages sideways until the button is on screen.
    @MainActor
    func reveal(_ button: XCUIElement, in row: XCUIElement) {
        for _ in 0..<6 where !button.isHittable {
            row.swipeLeft()
        }
    }
}
