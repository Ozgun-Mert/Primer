import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import Vision

/// Finds what stays in front when the background changes: the people, or without people the
/// main object, such as a pet or a product. Tests swap it for a made-up mask.
public struct ForegroundFinder: Sendable {
    /// The coarse mask of the upright photo, white in front and black behind, or nil if
    /// nothing stands out.
    let coarseMask: @Sendable (Data) -> CGImage?

    /// Creates a finder from a function that gives the coarse mask of a photo file.
    public init(coarseMask: @escaping @Sendable (Data) -> CGImage?) {
        self.coarseMask = coarseMask
    }

    /// Vision's person mask, or its mask of the main object when no person is in the photo.
    public static let vision = ForegroundFinder { photo in
        VisionForeground.mask(of: photo)
    }
}

/// Asks Vision for the parts of a photo that stand in front.
enum VisionForeground {
    /// A person mask covering less than this share of the photo means nobody is there.
    static let smallestPersonShare = 0.005

    /// The upright mask: people first, the main object otherwise.
    static func mask(of photo: Data) -> CGImage? {
        let orientation = PhotoHeader(of: photo)?.orientation ?? .up
        let handler = VNImageRequestHandler(data: photo, orientation: orientation)
        let context = CIContext()
        let people = VNGeneratePersonSegmentationRequest()
        people.qualityLevel = .accurate
        if (try? handler.perform([people])) != nil, let buffer = people.results?.first?.pixelBuffer
        {
            let mask = CIImage(cvPixelBuffer: buffer)
            if share(of: mask, context: context) >= smallestPersonShare {
                return context.createCGImage(mask, from: mask.extent)
            }
        }
        let objects = VNGenerateForegroundInstanceMaskRequest()
        guard (try? handler.perform([objects])) != nil,
            let observation = objects.results?.first,
            let buffer = try? observation.generateMask(forInstances: observation.allInstances)
        else { return nil }
        let mask = CIImage(cvPixelBuffer: buffer)
        return context.createCGImage(mask, from: mask.extent)
    }

    /// The share of the mask that is white.
    private static func share(of mask: CIImage, context: CIContext) -> Double {
        let average = mask.applyingFilter(
            "CIAreaAverage", parameters: [kCIInputExtentKey: CIVector(cgRect: mask.extent)])
        var pixel = [Float](repeating: 0, count: 4)
        pixel.withUnsafeMutableBytes { memory in
            guard let start = memory.baseAddress else { return }
            context.render(
                average, toBitmap: start, rowBytes: 16,
                bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBAf, colorSpace: nil)
        }
        return Double(pixel[0])
    }
}
