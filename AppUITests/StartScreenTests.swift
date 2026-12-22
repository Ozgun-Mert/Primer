import XCTest

/// Taps through the first screen like a person, at the normal and at the largest text size.
final class StartScreenTests: XCTestCase {
    /// iOS's own name for its largest text size, as set under Accessibility, Larger Text.
    private let largestTextSize = "UIContentSizeCategoryAccessibilityExtraExtraExtraLarge"

    @MainActor
    func testStartScreenOffersToChooseAPhoto() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "Start screen")
        try app.performAccessibilityAudit()
    }

    @MainActor
    func testStartScreenWorksAtTheLargestTextSize() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", largestTextSize]
        app.launch()

        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "Start screen, largest text")
        try app.performAccessibilityAudit()
    }

    /// Keeps a PNG of the screen in the test results, so it can be opened on Windows.
    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let picture = app.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: picture, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
