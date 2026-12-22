import XCTest

extension XCTestCase {
    /// Keeps a PNG of the screen in the test results, so it can be opened on Windows.
    @MainActor
    func attachScreenshot(of app: XCUIApplication, named name: String) {
        let picture = app.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: picture, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
