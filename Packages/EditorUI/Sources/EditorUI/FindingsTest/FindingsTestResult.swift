#if DEBUG
    import CoreGraphics
    import EditCore
    import Foundation
    import PhotoEngine

    /// Everything the face detection test screen shows for one photo.
    struct FindingsTestResult: Sendable {
        /// Large enough to judge the points on a phone, small enough to draw quickly.
        static let previewSide = 2_048

        /// The photo, upright and small enough for the screen.
        let preview: CGImage

        /// Where Vision sees people, or nil if it found none or couldn't run.
        let personMask: CGImage?

        /// What both face requests found, ready to export without the photo.
        let recording: RecordedFindings

        /// Runs both face requests and the person mask on the photo, away from the screen.
        static func make(from photo: Data) async throws -> FindingsTestResult {
            guard let preview = PreviewPicture.upright(of: photo, longestSide: previewSide) else {
                throw UnreadablePhoto()
            }
            let recording = try await FindingsRecorder.record(photo)
            // The mask is only a help for judging, so the screen still works without it.
            let personMask = try? PersonMask.picture(for: photo)
            return FindingsTestResult(
                preview: preview, personMask: personMask, recording: recording)
        }
    }
#endif
