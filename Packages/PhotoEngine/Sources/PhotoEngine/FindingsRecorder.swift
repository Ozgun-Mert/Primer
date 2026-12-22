import EditCore
import Foundation

/// Records what both face requests find in a photo, so it can be saved without the photo.
public enum FindingsRecorder {
    /// Runs the older and the newer face request on the photo and keeps both results.
    public static func record(_ photo: Data) async throws -> RecordedFindings {
        guard let header = PhotoHeader(of: photo) else { throw UnreadablePhoto() }
        let older = try await VisionPeopleFinder(faceRequest: .older).findings(in: photo)
        let newer = try await VisionPeopleFinder(faceRequest: .newer).findings(in: photo)
        return RecordedFindings(
            photoWidth: header.uprightWidth,
            photoHeight: header.uprightHeight,
            olderFaceRequest: older,
            newerFaceRequest: newer
        )
    }
}
