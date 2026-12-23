import XCTest

/// Makeup, tapped through like a person, on a computer-made face with invented face findings,
/// because Vision doesn't find faces in the simulator.
final class MakeupTests: XCTestCase {
    @MainActor
    func testLipstickTakesTwoTaps() throws {
        let app = openFace()
        let photo = app.images["Your photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))

        // The made-up face has its upper lip at these shares of the photo.
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.534)).tap()
        let rose = app.buttons["Rose"]
        XCTAssertTrue(rose.waitForExistence(timeout: 10), "Tapping the lips opens lipstick.")
        rose.tap()

        XCTAssertTrue(rose.isSelected, "The chosen shade is marked.")
        XCTAssertTrue(app.buttons["Undo"].isEnabled, "Lipstick can be undone.")
        XCTAssertTrue(app.sliders["Strength"].waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "Lipstick")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    @MainActor
    func testLookTakesTwoTaps() throws {
        let app = openFace()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Face", in: app).tap()
        let natural = app.buttons["Natural"]
        XCTAssertTrue(natural.waitForExistence(timeout: 10), "The Face tool opens on the looks.")
        natural.tap()

        XCTAssertTrue(natural.isSelected, "The chosen look is marked.")
        let strength = app.sliders["Strength"]
        XCTAssertTrue(strength.waitForExistence(timeout: 5), "One slider sets the whole look.")
        strength.adjust(toNormalizedSliderPosition: 0.8)
        attachScreenshot(of: app, named: "Natural look")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
        app.buttons["Undo"].tap()
        XCTAssertTrue(natural.isSelected, "Undo takes back the slider, then the look.")
    }

    @MainActor
    func testRemovingASpotTakesThreeTaps() throws {
        let app = openFace()
        let photo = app.images["Your photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))

        toggle("Face", in: app).tap()
        let spots = app.buttons["Spots"]
        XCTAssertTrue(spots.waitForExistence(timeout: 10))
        spots.tap()
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.43, dy: 0.47)).tap()

        XCTAssertTrue(app.staticTexts["Spots removed: 1"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Undo"].isEnabled, "Removing a spot can be undone.")
        attachScreenshot(of: app, named: "Spots")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    @MainActor
    func testSkinHasTwoSliders() throws {
        let app = openFace()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Face", in: app).tap()
        let skin = app.buttons["Skin"]
        XCTAssertTrue(skin.waitForExistence(timeout: 10))
        skin.tap()
        let even = app.sliders["Even skin"]
        XCTAssertTrue(even.waitForExistence(timeout: 5))
        XCTAssertTrue(app.sliders["Dark circles"].exists)
        even.adjust(toNormalizedSliderPosition: 0.8)

        XCTAssertTrue(app.buttons["Undo"].isEnabled, "Even skin can be undone.")
        attachScreenshot(of: app, named: "Skin")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    @MainActor
    func testWhitenTeethTakesTwoTaps() throws {
        let app = openFace()
        let photo = app.images["Your photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))

        // The made-up face's mouth is open a little at this point.
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).tap()
        let whiten = app.buttons["Whiten teeth"]
        XCTAssertTrue(whiten.waitForExistence(timeout: 10), "Tapping the mouth opens the teeth.")
        whiten.tap()

        XCTAssertTrue(whiten.isSelected, "Whiter teeth are switched on.")
        XCTAssertTrue(app.sliders["Strength"].waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "Teeth")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)

        toggle("Face", in: app).tap()
        toggle("Face", in: app).tap()
        reveal(app.buttons["Eyes"], in: app.scrollViews["Face rows"])
        app.buttons["Eyes"].tap()
        XCTAssertTrue(app.buttons["Brighten eyes"].waitForExistence(timeout: 5))
        app.buttons["Fix red eyes"].tap()
        XCTAssertTrue(app.buttons["Fix red eyes"].isSelected)
    }

    @MainActor
    func testFaceButtonOpensEveryPart() throws {
        let app = openFace()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Face", in: app).tap()
        for part in ["Lipstick", "Blush", "Eyeshadow", "Eyeliner", "Eyebrows"] {
            let button = app.buttons[part]
            XCTAssertTrue(button.waitForExistence(timeout: 10), "\(part) is in the row of parts.")
            reveal(button, in: app.scrollViews["Face rows"])
            button.tap()
            XCTAssertTrue(app.buttons["None"].waitForExistence(timeout: 5))
        }
        app.buttons["Black"].tap()
        XCTAssertTrue(app.buttons["Black"].isSelected)
        attachScreenshot(of: app, named: "Eyebrows")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    @MainActor
    func testMakeupWorksAtTheLargestTextSize() throws {
        let largestText = [
            "-UIPreferredContentSizeCategoryName",
            "UIContentSizeCategoryAccessibilityExtraExtraExtraLarge",
        ]
        let app = openFace(extraArguments: largestText)
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Face", in: app).tap()
        XCTAssertTrue(app.buttons["None"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "Makeup, largest text")
        waitUntilDrawn(app)
        try auditAccessibility(of: app)
    }

    @MainActor
    func testPhotoWithoutAFaceSaysSo() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestPicture"]
        app.launch()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))

        toggle("Face", in: app).tap()
        let noFace = app.staticTexts["Primer can't find a face. Use a photo that faces the camera."]
        XCTAssertTrue(noFace.waitForExistence(timeout: 60))
        try auditAccessibility(of: app)
    }

    @MainActor
    private func openFace(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestFace"] + extraArguments
        app.launch()
        return app
    }
}
