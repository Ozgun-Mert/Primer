import CoreGraphics
import EditCore
import Foundation
import Vision

/// Finds faces with `DetectFaceLandmarksRequest`, Vision's newer way.
enum NewerFaceRequest {
    static func faces(
        in photo: Data, orientation: CGImagePropertyOrientation
    ) async throws -> [FaceFindings] {
        let observations = try await DetectFaceLandmarksRequest().perform(
            on: photo, orientation: orientation)
        return observations.map(face(from:))
    }

    private static func face(from observation: FaceObservation) -> FaceFindings {
        let box = observation.boundingBox.cgRect
        var face = FaceFindings(box: VisionPosition.photoArea(of: box))
        guard let landmarks = observation.landmarks else { return face }
        // Vision gives each point as a fraction of the face's box.
        func points(_ region: FaceObservation.Landmarks2D.Region) -> [Position] {
            region.points.map {
                VisionPosition.photoPosition(of: CGPoint(x: $0.x, y: $0.y), within: box)
            }
        }
        face.faceContour = points(landmarks.faceContour)
        face.leftEye = points(landmarks.leftEye)
        face.rightEye = points(landmarks.rightEye)
        face.leftEyebrow = points(landmarks.leftEyebrow)
        face.rightEyebrow = points(landmarks.rightEyebrow)
        face.nose = points(landmarks.nose)
        face.noseCrest = points(landmarks.noseCrest)
        face.medianLine = points(landmarks.medianLine)
        face.outerLips = points(landmarks.outerLips)
        face.innerLips = points(landmarks.innerLips)
        face.leftPupil = points(landmarks.leftPupil)
        face.rightPupil = points(landmarks.rightPupil)
        return face
    }
}
