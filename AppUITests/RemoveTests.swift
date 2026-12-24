import XCTest

/// Removing objects, tapped through like a person.
final class RemoveTests: XCTestCase {
    @MainActor
    func testRemovingTakesTwoTaps() throws {
        let app = openFace()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Remove", in: app).tap()
        let photo = app.images["Your photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))
        // Brushing over a piece of the plain background.
        let start = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.12))
        let end = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.12))
        start.press(forDuration: 0.1, thenDragTo: end)

        XCTAssertTrue(app.staticTexts["Objects removed: 1"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["Undo"].isEnabled, "The removal can be undone.")
        attachScreenshot(of: app, named: "Removed")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }
}
