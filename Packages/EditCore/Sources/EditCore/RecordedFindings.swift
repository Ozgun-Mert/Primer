/// What Apple's detection found in one photo, saved without the photo.
///
/// Recorded on the owner's phone, these let tests use real positions without ever putting a
/// picture of a real person into the repository. Both face requests are kept, because
/// milestone 1 compares them.
public struct RecordedFindings: Codable, Equatable, Sendable {
    /// The format of a recording, so a later app can still read one saved today.
    public var version = 1

    /// The width of the upright photo in pixels.
    public var photoWidth: Int

    /// The height of the upright photo in pixels.
    public var photoHeight: Int

    /// What the older face request, VNDetectFaceLandmarksRequest, found.
    public var olderFaceRequest: PhotoFindings

    /// What the newer face request, DetectFaceLandmarksRequest, found.
    public var newerFaceRequest: PhotoFindings

    /// Creates a recording of one photo's findings and its upright size.
    public init(
        photoWidth: Int,
        photoHeight: Int,
        olderFaceRequest: PhotoFindings,
        newerFaceRequest: PhotoFindings
    ) {
        self.photoWidth = photoWidth
        self.photoHeight = photoHeight
        self.olderFaceRequest = olderFaceRequest
        self.newerFaceRequest = newerFaceRequest
    }
}
