import CoreGraphics
import CoreImage
import Foundation
import Vision

/// Where Vision sees people in a photo: white for people and black for everything else.
public enum PersonMask {
    /// The mask of everyone in the photo, upright, or nil if Vision gave none.
    ///
    /// Vision makes the mask smaller than the photo. Milestone 7 fits its edges to the full size.
    public static func picture(for photo: Data) throws -> CGImage? {
        let orientation = PhotoHeader(of: photo)?.orientation ?? .up
        let request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .accurate
        let handler = VNImageRequestHandler(data: photo, orientation: orientation)
        try handler.perform([request])
        guard let mask = request.results?.first?.pixelBuffer else { return nil }
        let picture = CIImage(cvPixelBuffer: mask)
        return CIContext().createCGImage(picture, from: picture.extent)
    }
}
