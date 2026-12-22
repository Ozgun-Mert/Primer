import CoreGraphics
import EditCore
import Foundation
import Vision

/// Finds faces with `VNDetectFaceLandmarksRequest`, Vision's older way.
enum OlderFaceRequest {
    static func faces(
        in photo: Data, orientation: CGImagePropertyOrientation
    ) throws -> [FaceFindings] {
        let request = VNDetectFaceLandmarksRequest()
        let handler = VNImageRequestHandler(data: photo, orientation: orientation)
        try handler.perform([request])
        return (request.results ?? []).map(face(from:))
    }

    private static func face(from observation: VNFaceObservation) -> FaceFindings {
        let box = observation.boundingBox
        let landmarks = observation.landmarks
        // Vision gives each point as a fraction of the face's box.
        func points(_ region: VNFaceLandmarkRegion2D?) -> [Position] {
            (region?.normalizedPoints ?? []).map {
                VisionPosition.photoPosition(of: $0, within: box)
            }
        }
        var face = FaceFindings(box: VisionPosition.photoArea(of: box))
        face.faceContour = points(landmarks?.faceContour)
        face.leftEye = points(landmarks?.leftEye)
        face.rightEye = points(landmarks?.rightEye)
        face.leftEyebrow = points(landmarks?.leftEyebrow)
        face.rightEyebrow = points(landmarks?.rightEyebrow)
        face.nose = points(landmarks?.nose)
        face.noseCrest = points(landmarks?.noseCrest)
        face.medianLine = points(landmarks?.medianLine)
        face.outerLips = points(landmarks?.outerLips)
        face.innerLips = points(landmarks?.innerLips)
        face.leftPupil = points(landmarks?.leftPupil)
        face.rightPupil = points(landmarks?.rightPupil)
        return face
    }
}
