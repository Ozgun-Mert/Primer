import XCTest

/// The background tool, tapped through like a person, on a computer-made face with a made-up
/// foreground, because Vision finds no person in a drawing.
final class BackgroundTests: XCTestCase {
    @MainActor
    func testBlurTakesTwoTaps() throws {
        let app = openFace()
        let photo = app.images["Your photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))

        // The top left corner is background in the made-up foreground.
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.08)).tap()
        let blur = app.buttons["Blur"]
        XCTAssertTrue(blur.waitForExistence(timeout: 10), "Tapping the background opens it.")
        blur.tap()

        XCTAssertTrue(blur.isSelected, "Blur is marked as chosen.")
        let strength = app.sliders["Blur strength"]
        XCTAssertTrue(strength.waitForExistence(timeout: 5))
        strength.adjust(toNormalizedSliderPosition: 0.9)
        XCTAssertTrue(app.buttons["Undo"].isEnabled, "The blur can be undone.")
        attachScreenshot(of: app, named: "Blurred background")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    @MainActor
    func testBackgroundButtonOpensTheTool() throws {
        let app = openFace()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Background", in: app).tap()
        XCTAssertTrue(app.buttons["Blur"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["None"].isSelected, "The background starts unchanged.")
    }
}
