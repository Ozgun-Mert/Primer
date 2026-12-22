import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO
import Vision

/// Finds the most important thing in a photo without people, such as a plate or a flower,
/// so smart crop can put it in the middle.
enum MainObjectFinder {
    /// The mask is looked at this small, which is plenty for a crop's position.
    private static let maskSide = 256

    /// A mask pixel brighter than this belongs to the object.
    private static let objectBrightness: UInt8 = 128

    /// The rectangle around the main object on the upright photo, or nil if Vision saw none.
    static func area(in photo: Data, orientation: CGImagePropertyOrientation) throws -> Area? {
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(data: photo, orientation: orientation)
        try handler.perform([request])
        guard let observation = request.results?.first else { return nil }
        let mask = try observation.generateMask(forInstances: observation.allInstances)
        return bounds(of: CIImage(cvPixelBuffer: mask))
    }

    /// The rectangle around the bright part of a mask, as fractions of the mask.
    private static func bounds(of mask: CIImage) -> Area? {
        let scale = Double(maskSide) / Double(max(mask.extent.width, mask.extent.height, 1))
        let small = mask.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let width = max(Int(small.extent.width), 1)
        let height = max(Int(small.extent.height), 1)
        guard let picture = CIContext().createCGImage(small, from: small.extent) else { return nil }
        let grey = CGColorSpaceCreateDeviceGray()
        var bytes = [UInt8](repeating: 0, count: width * height)
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width, space: grey, bitmapInfo: CGImageAlphaInfo.none.rawValue)
            context?.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return brightBounds(in: bytes, width: width, height: height)
    }

    /// The first row of `bytes` is the top of the mask.
    private static func brightBounds(in bytes: [UInt8], width: Int, height: Int) -> Area? {
        var left = width
        var right = -1
        var top = height
        var bottom = -1
        for row in 0..<height {
            for column in 0..<width where bytes[row * width + column] >= objectBrightness {
                left = min(left, column)
                right = max(right, column)
                top = min(top, row)
                bottom = max(bottom, row)
            }
        }
        guard right >= left, bottom >= top else { return nil }
        return Area(
            x: Double(left) / Double(width),
            y: Double(top) / Double(height),
            width: Double(right - left + 1) / Double(width),
            height: Double(bottom - top + 1) / Double(height)
        )
    }
}
