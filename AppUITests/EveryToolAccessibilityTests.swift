import XCTest

/// Task 11.2: every tool can be used at the largest text size, and the accessibility audit,
/// which also checks what VoiceOver reads, passes with each one open.
final class EveryToolAccessibilityTests: XCTestCase {
    /// iOS's own name for its largest text size, as set under Accessibility, Larger Text.
    private let largestTextSize = "UIContentSizeCategoryAccessibilityExtraExtraExtraLarge"

    @MainActor
    func testEveryToolAtTheLargestTextSize() throws {
        let app = openFace(extraArguments: ["-UIPreferredContentSizeCategoryName", largestTextSize])
        XCTAssertTrue(app.images["Your photo"].waitForExistence(timeout: 15))

        for tool in ["Background", "Remove", "Light", "Filters", "Face", "Crop"] {
            let button = toggle(tool, in: app)
            if !button.isHittable { app.scrollViews.firstMatch.swipeLeft() }
            XCTAssertTrue(button.waitForExistence(timeout: 10), "\(tool) is in the tool bar")
            button.tap()
            waitUntilDrawn(app)
            attachScreenshot(of: app, named: "\(tool) at the largest text size")
            try auditAccessibility(of: app)
            toggle(tool, in: app).tap()
        }
    }
}
