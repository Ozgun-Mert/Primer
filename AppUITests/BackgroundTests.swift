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

    @MainActor
    func testAnotherPhotoTakesThreeTaps() throws {
        let app = openFace()
        let photo = app.images["Your photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))

        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.08)).tap()
        let other = app.buttons["Photo"]
        XCTAssertTrue(other.waitForExistence(timeout: 10))
        other.tap()
        // In test builds, this list stands in for Apple's photo picker.
        let testPhoto = app.buttons["Computer-made photo"]
        XCTAssertTrue(testPhoto.waitForExistence(timeout: 10))
        testPhoto.tap()

        XCTAssertTrue(waitUntilSelected(other), "Photo is marked as chosen.")
        XCTAssertTrue(app.buttons["Undo"].isEnabled, "The new background can be undone.")
        attachScreenshot(of: app, named: "Other photo behind")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    @MainActor
    func testPlainColourTakesThreeTaps() throws {
        let app = openFace()
        let photo = app.images["Your photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))

        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.08)).tap()
        let colour = app.buttons["Colour"]
        XCTAssertTrue(colour.waitForExistence(timeout: 10))
        colour.tap()
        let blue = app.buttons["Sky blue"]
        XCTAssertTrue(blue.waitForExistence(timeout: 5), "The colours show.")
        blue.tap()

        XCTAssertTrue(blue.isSelected, "The chosen colour is marked.")
        attachScreenshot(of: app, named: "Sky blue behind")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    /// Waits until a button reports that it is chosen.
    @MainActor
    private func waitUntilSelected(_ button: XCUIElement) -> Bool {
        let chosen = NSPredicate(format: "isSelected == true")
        let result = XCTWaiter.wait(
            for: [XCTNSPredicateExpectation(predicate: chosen, object: button)], timeout: 10)
        return result == .completed
    }
}
