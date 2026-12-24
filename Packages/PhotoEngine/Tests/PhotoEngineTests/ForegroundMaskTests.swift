import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

/// Task 7.1 on the Mac: Vision's small mask, enlarged to the picture, gets edges that fit the
/// picture's own pixels, also when the camera stored the photo turned.
struct ForegroundMaskTests {
    static let width = 600
    static let height = 450
    static let radius = 150.0

    /// A white disc on a dark background, as the camera stored it.
    static func picture(orientation: CGImagePropertyOrientation) throws -> CIImage {
        let upright = try #require(disc(width: width, height: height, radius: radius, soft: 0))
        return CIImage(cgImage: upright).oriented(orientation.inverse)
    }

    /// Vision's mask is far smaller and a little off: a quarter of the size, the disc too large.
    static func coarseMask() throws -> CGImage {
        try #require(disc(width: width / 4, height: height / 4, radius: (radius + 8) / 4, soft: 2))
    }

    static func disc(width: Int, height: Int, radius: Double, soft: Double) -> CGImage? {
        guard
            let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return nil }
        for row in 0..<height {
            for column in 0..<width {
                let distance = hypot(
                    Double(column) + 0.5 - Double(width) / 2, Double(row) + 0.5 - Double(height) / 2
                )
                let inside =
                    soft > 0
                    ? min(max((radius - distance) / soft + 0.5, 0), 1) : (distance < radius ? 1 : 0)
                let grey = 0.1 + 0.8 * inside
                context.setFillColor(gray: soft > 0 ? inside : grey, alpha: 1)
                context.fill(CGRect(x: column, y: row, width: 1, height: 1))
            }
        }
        return context.makeImage()
    }

    /// The mask's values, upright, from the top row down.
    static func uprightValues(_ mask: CIImage, orientation: CGImagePropertyOrientation) throws
        -> GreyPicture
    {
        let upright = mask.oriented(orientation)
        let moved = upright.transformed(
            by: CGAffineTransform(translationX: -upright.extent.minX, y: -upright.extent.minY))
        var pixels = [Float](repeating: 0, count: width * height * 4)
        pixels.withUnsafeMutableBytes { memory in
            guard let start = memory.baseAddress else { return }
            CIContext().render(
                moved, toBitmap: start, rowBytes: width * 16,
                bounds: CGRect(x: 0, y: 0, width: width, height: height), format: .RGBAf,
                colorSpace: nil)
        }
        return GreyPicture(
            width: width, height: height,
            values: stride(from: 0, to: pixels.count, by: 4).map { pixels[$0] })
    }

    @Test(arguments: [CGImagePropertyOrientation.up, .right, .downMirrored])
    func edgesFitThePicture(orientation: CGImagePropertyOrientation) throws {
        let picture = try Self.picture(orientation: orientation)
        let fitted = try #require(
            ForegroundMask(context: CIContext()).fitted(
                Self.coarseMask(), to: picture, orientation: orientation))
        #expect(fitted.extent == picture.extent)
        let mask = try Self.uprightValues(fitted, orientation: orientation)
        let (middleX, middleY) = (Self.width / 2, Self.height / 2)
        #expect(mask[x: middleX, y: middleY] > 0.95)
        #expect(mask[x: 10, y: 10] < 0.05)
        // Along the middle row, the mask passes 0.5 within two pixels of the disc's edge.
        let crossing = (middleX..<Self.width).first { mask[x: $0, y: middleY] < 0.5 }
        let edge = try #require(crossing)
        #expect(abs(Double(edge - middleX) - Self.radius) <= 2)
    }
}
