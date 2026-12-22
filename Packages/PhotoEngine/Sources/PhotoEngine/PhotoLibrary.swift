import Foundation
import Photos

/// Adds finished photos to Apple's Photos app.
public enum PhotoLibrary {
    /// The error when the user hasn't allowed Primer to add photos.
    public struct AccessRefused: Error {
        /// Creates the error.
        public init() {}
    }

    /// Adds the file to Photos as a new photo. The original stays as it was.
    ///
    /// The first time, iOS asks the user to allow adding photos. That is the only permission
    /// Primer asks for.
    public static func add(_ file: Data) async throws {
        let access = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard access == .authorized || access == .limited else { throw AccessRefused() }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: file, options: nil)
        }
    }
}
