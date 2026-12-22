import CoreGraphics
import EditCore
import Foundation
import Vision

/// Finds faces and people with Apple's Vision framework.
public struct VisionPeopleFinder: PeopleFinder {
    /// Apple's two ways of finding the points of a face. Milestone 1 compares them on real photos.
    public enum FaceRequest: CaseIterable, Sendable {
        /// `VNDetectFaceLandmarksRequest`, which a developer found still works well on iOS 26.
        case older

        /// `DetectFaceLandmarksRequest`, which developers report gives shifted points on iOS 26.
        case newer
    }

    /// Which of Apple's face requests this finder uses.
    public let faceRequest: FaceRequest

    /// Creates a finder that uses the given face request.
    public init(faceRequest: FaceRequest) {
        self.faceRequest = faceRequest
    }

    public func findings(in photo: Data) async throws -> PhotoFindings {
        let orientation = PhotoHeader(of: photo)?.orientation ?? .up
        let faces: [FaceFindings]
        switch faceRequest {
        case .older:
            faces = try OlderFaceRequest.faces(in: photo, orientation: orientation)
        case .newer:
            faces = try await NewerFaceRequest.faces(in: photo, orientation: orientation)
        }
        var bodyRequest = DetectHumanRectanglesRequest()
        bodyRequest.upperBodyOnly = false
        let bodies = try await bodyRequest.perform(on: photo, orientation: orientation)
        return PhotoFindings(
            faces: faces,
            bodies: bodies.map { VisionPosition.photoArea(of: $0.boundingBox.cgRect) }
        )
    }
}
