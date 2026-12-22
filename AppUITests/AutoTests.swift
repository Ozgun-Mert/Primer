import XCTest

/// Auto, light and filters, tapped through like a person, with a computer-made photo.
final class AutoTests: XCTestCase {
    @MainActor
    func testAutoSwitchesOnAndOffWithOneTapEach() throws {
        let app = openEditor()
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 10))
        let auto = toggle("Auto", in: app)

        auto.tap()
        XCTAssertTrue(waitUntilOn(auto, true), "One tap switches Auto on.")
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        attachScreenshot(of: app, named: "Auto on")
        try auditAccessibility(of: app)

        auto.tap()
        XCTAssertTrue(waitUntilOn(auto, false), "A second tap switches Auto off.")
    }

    @MainActor
    func openEditor(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestPicture"] + extraArguments
        app.launch()
        return app
    }

    /// A toggle shows up as a button or as a switch, depending on the system.
    @MainActor
    func toggle(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[name]
        return button.exists ? button : app.switches[name]
    }

    /// Waits until a toggle shows the wanted state, which it reports as its value.
    @MainActor
    func waitUntilOn(_ toggle: XCUIElement, _ wanted: Bool) -> Bool {
        let state = NSPredicate(format: "value == %@", wanted ? "1" : "0")
        let result = XCTWaiter.wait(
            for: [XCTNSPredicateExpectation(predicate: state, object: toggle)], timeout: 10)
        return result == .completed
    }
}
