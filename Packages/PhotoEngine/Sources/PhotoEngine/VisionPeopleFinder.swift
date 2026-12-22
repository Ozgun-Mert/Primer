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
        // Bodies and the main object only improve the crop, so a photo still opens when
        // Vision can't find them, as on some simulators.
        let bodies = (try? await findBodies(in: photo, orientation: orientation)) ?? []
        let mainObject =
            faces.isEmpty && bodies.isEmpty
            ? (try? MainObjectFinder.area(in: photo, orientation: orientation)) : nil
        return PhotoFindings(faces: faces, bodies: bodies, mainObject: mainObject)
    }

    private func findBodies(in photo: Data, orientation: CGImagePropertyOrientation) async throws
        -> [Area]
    {
        var request = DetectHumanRectanglesRequest()
        request.upperBodyOnly = false
        let bodies = try await request.perform(on: photo, orientation: orientation)
        return bodies.map { VisionPosition.photoArea(of: $0.boundingBox.cgRect) }
    }
}
