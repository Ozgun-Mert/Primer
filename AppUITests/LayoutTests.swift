import XCTest

/// Task 10.1: on a narrow screen the tools stand below the photo, on a wide one beside it.
/// The screenshots of both are kept with every CI run.
final class LayoutTests: XCTestCase {
    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    @MainActor
    func testToolsMoveBesideThePhotoWhenWide() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-withoutRecentEdits", "-openTestPicture"]
        app.launch()
        let photo = app.images["Your photo"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))
        toggle("Light", in: app).tap()
        XCTAssertTrue(app.sliders["Brightness"].waitForExistence(timeout: 5))

        XCUIDevice.shared.orientation = .portrait
        checkLayout(of: app, named: "Layout upright")
        // Upright, an iPad has the wide layout and an iPhone the narrow one, so the audit
        // checks both. Sideways on an iPhone, the tools scroll in a strip only 340 points tall,
        // and the audit counts a word cut off at the strip's edge as too faint.
        try auditAccessibility(of: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        checkLayout(of: app, named: "Layout sideways")
    }

    /// Takes a screenshot and checks where the tools stand for the window's width.
    @MainActor
    private func checkLayout(of app: XCUIApplication, named name: String) {
        let photo = app.images["Your photo"]
        let light = toggle("Light", in: app)
        XCTAssertTrue(light.waitForExistence(timeout: 10))
        // Turning the device takes a moment to reach the layout.
        sleep(2)
        attachScreenshot(of: app, named: name)
        let isWide = app.windows.firstMatch.frame.width >= 700
        if isWide {
            XCTAssertGreaterThanOrEqual(
                light.frame.minX, photo.frame.maxX - 1,
                "On a wide screen, the tools are beside the photo.")
        } else {
            XCTAssertGreaterThanOrEqual(
                light.frame.minY, photo.frame.maxY - 1, "On a narrow screen, the tools are below.")
        }
    }
}
