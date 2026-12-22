import EditCore
import Foundation

/// A copy of the saved photo in the app's temporary folder, so it can be shared as a file.
enum SharedCopy {
    /// Writes the file and returns where it is, or nil if it couldn't be written.
    static func write(_ file: Data, format: PhotoFormat) -> URL? {
        let name = "Edited photo." + format.fileExtension
        let place = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try file.write(to: place, options: .atomic)
            return place
        } catch {
            return nil
        }
    }
}
