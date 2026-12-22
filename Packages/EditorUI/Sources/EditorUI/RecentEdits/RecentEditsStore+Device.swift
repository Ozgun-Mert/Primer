import EditCore
import Foundation

extension RecentEditsStore {
    /// The store in the app's private folder, which only Primer can see.
    static func onThisDevice() -> RecentEditsStore {
        let appFolder = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        ).first
        let folder = appFolder ?? FileManager.default.temporaryDirectory
        return RecentEditsStore(folder: folder.appendingPathComponent("Recent edits"))
    }
}
