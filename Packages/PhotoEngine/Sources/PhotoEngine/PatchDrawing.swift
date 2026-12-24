import CoreGraphics
import CoreImage
import EditCore
import Foundation

/// Lets EditCore change one piece of a picture, so that the photo gets exactly the numbers that
/// EditCore's tests check.
///
/// The pixels of the piece are read as light amounts in sRGB, changed by EditCore, and laid back
/// over the picture through a mask that is 0 wherever EditCore changed nothing. Every pixel
/// outside the changed area keeps its exact value.
struct PatchDrawing {
    let context: CIContext

    /// The colour space of the patches, which EditCore's colour maths works in. Values may go
    /// below 0 and above 1 for colours outside sRGB.
    private static var patchColours: CGColorSpace? {
        CGColorSpace(name: CGColorSpace.extendedLinearSRGB)
    }

    /// The picture with the piece at `area`, counted from the top left of this picture's own
    /// pixels, changed by `paint`. When `paint` gives nil, the picture stays as it was.
    func painting(
        _ picture: CIImage, in area: PixelRect,
        _ paint: (MakeupPatch) -> (patch: MakeupPatch, weights: [Double])?
    ) -> CIImage {
        let extent = picture.extent
        let height = Int(extent.height)
        guard let colours = Self.patchColours, area.width > 0, area.height > 0 else {
            return picture
        }
        // Core Image counts from the bottom left, the area from the top left.
        let bounds = CGRect(
            x: extent.minX + CGFloat(area.x),
            y: extent.minY + CGFloat(height - area.y - area.height),
            width: CGFloat(area.width), height: CGFloat(area.height))
        let patch = MakeupPatch(area: area, pixels: pixels(of: picture, in: bounds, colours))
        guard let painted = paint(patch) else { return picture }
        let mask = painted.weights.flatMap { weight -> [Float] in
            let changed: Float = weight > 0 ? 1 : 0
            return [changed, changed, changed, 1]
        }
        let paintedPicture = Self.picture(painted.patch.pixels, size: area, colours, at: bounds)
        let maskPicture = Self.picture(mask, size: area, nil, at: bounds)
        return paintedPicture.applyingFilter(
            "CIBlendWithMask",
            parameters: [
                kCIInputBackgroundImageKey: picture, kCIInputMaskImageKey: maskPicture,
            ]
        ).cropped(to: extent)
    }

    /// The pixels inside `bounds` as red, green, blue and alpha, from the top row down.
    private func pixels(
        of picture: CIImage, in bounds: CGRect, _ colours: CGColorSpace
    ) -> [Float] {
        let width = Int(bounds.width)
        var pixels = [Float](repeating: 0, count: width * Int(bounds.height) * 4)
        pixels.withUnsafeMutableBytes { memory in
            guard let start = memory.baseAddress else { return }
            context.render(
                picture, toBitmap: start, rowBytes: width * 16, bounds: bounds, format: .RGBAf,
                colorSpace: colours)
        }
        return pixels
    }

    /// A picture made from pixels, from the top row down, placed at `bounds`.
    private static func picture(
        _ pixels: [Float], size: PixelRect, _ colours: CGColorSpace?, at bounds: CGRect
    ) -> CIImage {
        let data = pixels.withUnsafeBytes { Data($0) }
        return CIImage(
            bitmapData: data, bytesPerRow: size.width * 16,
            size: CGSize(width: size.width, height: size.height), format: .RGBAf,
            colorSpace: colours
        ).transformed(by: CGAffineTransform(translationX: bounds.minX, y: bounds.minY))
    }
}
