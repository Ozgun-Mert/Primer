import XCTest

/// Task 11.1: every common task from docs/SPEC.md, counted tap by tap. None may take more taps
/// than the spec's table allows, and three at most.
final class TapCountTests: XCTestCase {
    /// Taps an element and counts the tap.
    private final class Taps {
        private(set) var count = 0

        @MainActor
        func tap(_ element: XCUIElement) {
            XCTAssertTrue(element.waitForExistence(timeout: 15), "\(element) shows")
            element.tap()
            count += 1
        }

        @MainActor
        func tap(_ photo: XCUIElement, at x: Double, _ y: Double) {
            XCTAssertTrue(photo.waitForExistence(timeout: 15))
            photo.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
            count += 1
        }

        @MainActor
        func drag(on photo: XCUIElement, from start: CGVector, to end: CGVector) {
            XCTAssertTrue(photo.waitForExistence(timeout: 15))
            photo.coordinate(withNormalizedOffset: start)
                .press(forDuration: 0.1, thenDragTo: photo.coordinate(withNormalizedOffset: end))
            count += 1
        }
    }

    @MainActor
    private func open(_ argument: String = "-openTestFace") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", argument]
        app.launch()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 15))
        return app
    }

    @MainActor
    func testFixLightColourAndTiltTakesOneTap() {
        let app = open("-openTestPicture")
        let taps = Taps()
        taps.tap(toggle("Auto", in: app))
        XCTAssertTrue(waitUntilOn(toggle("Auto", in: app), true))
        XCTAssertLessThanOrEqual(taps.count, 1)
    }

    @MainActor
    func testStoryWithMeInTheMiddleTakesTwoTaps() {
        let app = open()
        let taps = Taps()
        taps.tap(toggle("Crop", in: app))
        taps.tap(app.buttons["Story"])
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        XCTAssertLessThanOrEqual(taps.count, 2)
    }

    @MainActor
    func testLipstickTakesTwoTaps() {
        let app = open()
        let taps = Taps()
        taps.tap(app.images["Your photo"], at: 0.5, 0.534)
        taps.tap(app.buttons["Rose"])
        XCTAssertTrue(app.buttons["Rose"].isSelected)
        XCTAssertLessThanOrEqual(taps.count, 2)
    }

    @MainActor
    func testFinishedLookTakesTwoTaps() {
        let app = open()
        let taps = Taps()
        taps.tap(toggle("Face", in: app))
        taps.tap(app.buttons["Natural"])
        XCTAssertTrue(app.buttons["Natural"].isSelected)
        XCTAssertLessThanOrEqual(taps.count, 2)
    }

    @MainActor
    func testPimpleTakesThreeTaps() {
        let app = open()
        let taps = Taps()
        taps.tap(toggle("Face", in: app))
        taps.tap(app.buttons["Spots"])
        taps.tap(app.images["Your photo"], at: 0.43, 0.47)
        XCTAssertTrue(app.staticTexts["Spots removed: 1"].waitForExistence(timeout: 15))
        XCTAssertLessThanOrEqual(taps.count, 3)
    }

    @MainActor
    func testWhitenTeethTakesTwoTaps() {
        let app = open()
        let taps = Taps()
        taps.tap(app.images["Your photo"], at: 0.5, 0.55)
        taps.tap(app.buttons["Whiten teeth"])
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        XCTAssertLessThanOrEqual(taps.count, 2)
    }

    @MainActor
    func testBlurredBackgroundTakesTwoTaps() {
        let app = open()
        let taps = Taps()
        taps.tap(app.images["Your photo"], at: 0.08, 0.08)
        taps.tap(app.buttons["Blur"])
        XCTAssertTrue(app.buttons["Blur"].isSelected)
        XCTAssertLessThanOrEqual(taps.count, 2)
    }

    @MainActor
    func testAnotherPhotoBehindTakesThreeTaps() {
        let app = open()
        let taps = Taps()
        taps.tap(app.images["Your photo"], at: 0.08, 0.08)
        taps.tap(app.buttons["Photo"])
        // In test builds, this list stands in for Apple's photo picker.
        taps.tap(app.buttons["Computer-made photo"])
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        XCTAssertLessThanOrEqual(taps.count, 3)
    }

    @MainActor
    func testRemovingAnObjectTakesTwoTaps() {
        let app = open()
        let taps = Taps()
        taps.tap(toggle("Remove", in: app))
        taps.drag(
            on: app.images["Your photo"], from: CGVector(dx: 0.15, dy: 0.12),
            to: CGVector(dx: 0.25, dy: 0.12))
        XCTAssertTrue(app.staticTexts["Objects removed: 1"].waitForExistence(timeout: 30))
        XCTAssertLessThanOrEqual(taps.count, 2)
    }

    @MainActor
    func testSavingTakesOneTap() {
        let app = open("-openTestPicture")
        toggle("Auto", in: app).tap()
        let taps = Taps()
        taps.tap(app.buttons["Save"])
        // The first save asks to add photos. That question is iOS's own, not a tap in Primer.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"].firstMatch
        if allow.waitForExistence(timeout: 10) { allow.tap() }
        XCTAssertTrue(app.staticTexts["Saved to Photos"].waitForExistence(timeout: 60))
        XCTAssertLessThanOrEqual(taps.count, 1)
    }
}
