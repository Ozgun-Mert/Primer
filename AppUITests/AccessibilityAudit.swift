import XCTest

extension XCTestCase {
    /// Runs Apple's accessibility audit and names every element it complains about, because
    /// the audit's own report only says "SwiftUI.AccessibilityNode".
    @MainActor
    func auditAccessibility(of app: XCUIApplication) throws {
        try app.performAccessibilityAudit { issue in
            let element = issue.element
            let name = element.map { "\($0.elementType.rawValue) \"\($0.label)\"" } ?? "no element"
            XCTFail("\(issue.compactDescription): \(name)")
            // The failure above already reports the issue, with the element's name.
            return true
        }
    }
}
