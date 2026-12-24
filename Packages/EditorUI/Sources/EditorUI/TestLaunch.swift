#if DEBUG
    import EditCore
    import Foundation
    import PhotoEngine

    /// Launch arguments that only test builds understand, so UI tests can start from a known
    /// state without Apple's photo picker.
    enum TestLaunch {
        /// Opens a computer-made photo in the editor.
        static let openTestPicture = "-openTestPicture"

        /// Opens a computer-made face in the editor, with the invented face findings that match
        /// it, because Vision doesn't find faces in the simulator.
        static let openTestFace = "-openTestFace"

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
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains(openTestFace) { return TestPicture.faceJPEG() }
            guard arguments.contains(openTestPicture) else { return nil }
            return TestPicture.jpeg()
        }

        /// The made-up foreground of the computer-made face, if the UI test opened it, because
        /// Vision finds no person in a drawing.
        static func foregroundFinder() -> ForegroundFinder? {
            guard ProcessInfo.processInfo.arguments.contains(openTestFace) else { return nil }
            return ForegroundFinder { _ in TestPicture.madeUpForeground() }
        }

        /// The photo that stands in for Apple's picker when choosing a background, if the UI
        /// test opened the computer-made face.
        static func backgroundPhoto() -> Data? {
            guard ProcessInfo.processInfo.arguments.contains(openTestFace) else { return nil }
            return TestPicture.jpeg()
        }

        /// What Vision would find in the computer-made face, if the UI test opened it.
        static func findings() -> PhotoFindings? {
            guard ProcessInfo.processInfo.arguments.contains(openTestFace) else { return nil }
            return PhotoFindings(
                faces: [TestPicture.madeUpFace], bodies: [TestPicture.madeUpFace.box])
        }
    }
#endif
