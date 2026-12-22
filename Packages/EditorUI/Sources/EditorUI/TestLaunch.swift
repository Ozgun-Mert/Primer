#if DEBUG
    import EditCore
    import Foundation
    import PhotoEngine

    /// Launch arguments that only test builds understand, so UI tests can start from a known
    /// state without Apple's photo picker.
    enum TestLaunch {
        /// Opens a computer-made photo in the editor.
        static let openTestPicture = "-openTestPicture"

        /// Deletes every recent edit before the first screen appears.
        static let withoutRecentEdits = "-withoutRecentEdits"

        /// Deletes the recent edits if the UI test asked for it.
        static func prepare(_ store: RecentEditsStore) {
            guard ProcessInfo.processInfo.arguments.contains(withoutRecentEdits) else { return }
            for edit in store.all() {
                try? store.delete(edit)
            }
        }

        /// The computer-made photo, if the UI test asked to open it.
        static func pictureToOpen() -> Data? {
            guard ProcessInfo.processInfo.arguments.contains(openTestPicture) else { return nil }
            return TestPicture.jpeg()
        }
    }
#endif
