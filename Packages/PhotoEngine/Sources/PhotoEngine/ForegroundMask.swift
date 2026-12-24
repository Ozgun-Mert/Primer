import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO

/// The coarse foreground mask fitted to one picture: 1 on the people or the main object and
/// 0 on the background, with edges that follow the picture's own pixels.
struct ForegroundMask {
    /// Edges are fitted at most this large, which keeps memory use within an iPhone's means.
    /// A larger picture gets the fitted mask enlarged smoothly.
    static let largestFittingSide = 3_072.0

    let context: CIContext

    /// The mask for `picture`, whose pixels are turned by `orientation` from the upright photo
    /// that `coarse` was found on.
    func fitted(
        _ coarse: CGImage, to picture: CIImage, orientation: CGImagePropertyOrientation
    ) -> CIImage? {
        let extent = picture.extent
        let scale = min(1, Self.largestFittingSide / max(extent.width, extent.height))
        let width = max(Int((extent.width * scale).rounded()), 1)
        let height = max(Int((extent.height * scale).rounded()), 1)
        let size = CGRect(x: 0, y: 0, width: width, height: height)
        let stored = CIImage(cgImage: coarse).oriented(orientation.inverse)
        let mask = Self.stretched(stored, to: size)
        let small = Self.stretched(picture, to: size)
        guard let screenColours = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let colours = channels(of: small, size: size, colours: screenColours)
        let coarseValues = channels(of: mask, size: size, colours: nil)[0]
        let fitted = MaskEdges.fitted(coarseValues, to: colours)
        let data = fitted.values.withUnsafeBytes { Data($0) }
        let result = CIImage(
            bitmapData: data, bytesPerRow: width * 4,
            size: CGSize(width: width, height: height), format: .Lf, colorSpace: nil)
        return Self.stretched(result, to: extent)
    }

    /// The picture scaled to fill exactly `frame`.
    static func stretched(_ picture: CIImage, to frame: CGRect) -> CIImage {
        let extent = picture.extent
        let move = CGAffineTransform(translationX: -extent.minX, y: -extent.minY)
            .concatenating(
                CGAffineTransform(
                    scaleX: frame.width / extent.width, y: frame.height / extent.height)
            )
            .concatenating(CGAffineTransform(translationX: frame.minX, y: frame.minY))
        return picture.clampedToExtent().transformed(by: move).cropped(to: frame)
    }

    /// The mask's numbers from the top row down, at its own size.
    func values(of mask: CIImage) -> GreyPicture {
        let moved = mask.transformed(
            by: CGAffineTransform(translationX: -mask.extent.minX, y: -mask.extent.minY))
        return channels(of: moved, size: moved.extent, colours: nil)[0]
    }

    /// Red, green and blue of the picture as numbers from the top row down. With no colour
    /// space, the numbers are read as they are, which suits masks.
    private func channels(of picture: CIImage, size: CGRect, colours: CGColorSpace?)
        -> [GreyPicture]
    {
        let (width, height) = (Int(size.width.rounded()), Int(size.height.rounded()))
        let pixels = context.pixels(of: picture, in: size, colours)
        return (0..<3).map { channel in
            GreyPicture(
                width: width, height: height,
                values: stride(from: channel, to: pixels.count, by: 4).map {
                    min(max(pixels[$0], 0), 1)
                })
        }
    }
}

extension CIContext {
    /// The pixels of `picture` inside `bounds` as red, green, blue and alpha, from the top row
    /// down, with the bounds' width and height rounded to whole pixels. Core Image is asked for
    /// whole pixels only, because bounds that start or end inside a pixel can make it write one
    /// row or column more than the memory holds.
    func pixels(of picture: CIImage, in bounds: CGRect, _ colours: CGColorSpace?) -> [Float] {
        let width = Int(bounds.width.rounded())
        let height = Int(bounds.height.rounded())
        let moved = picture.transformed(
            by: CGAffineTransform(translationX: -bounds.minX, y: -bounds.minY))
        var pixels = [Float](repeating: 0, count: width * height * 4)
        pixels.withUnsafeMutableBytes { memory in
            guard let start = memory.baseAddress else { return }
            render(
                moved, toBitmap: start, rowBytes: width * 16,
                bounds: CGRect(x: 0, y: 0, width: width, height: height), format: .RGBAf,
                colorSpace: colours)
        }
        return pixels
    }
}

extension CGImagePropertyOrientation {
    /// The orientation that turns an upright picture back into the stored pixels.
    var inverse: CGImagePropertyOrientation {
        switch self {
        case .left: .right
        case .right: .left
        default: self
        }
    }
}
