import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO

/// Draws makeup with the colour maths from EditCore, so that the photo gets exactly the numbers
/// the tests on all ten skin tones check.
///
/// For each area, the pixels around it are read as light amounts in sRGB, painted by
/// `MakeupPainter`, and laid back over the picture through a mask that is 0 wherever the painter
/// changed nothing. Every pixel outside the area keeps its exact value.
struct MakeupDrawing {
    let context: CIContext

    /// The colour space of the patches, which EditCore's colour maths works in. Values may go
    /// below 0 and above 1 for colours outside sRGB.
    private static var patchColours: CGColorSpace? {
        CGColorSpace(name: CGColorSpace.extendedLinearSRGB)
    }

    /// The picture with the makeup of every face.
    ///
    /// The recipe measures faces on the upright photo, `upright` is its size, and `orientation`
    /// says how this picture's pixels are turned from upright.
    func applying(
        _ makeup: MakeupEdit, to picture: CIImage, upright: PixelSize,
        orientation: CGImagePropertyOrientation
    ) -> CIImage {
        var picture = picture
        for face in makeup.faces {
            let areas = MakeupAreas(face: face.face, photo: upright)
            for choice in face.choices {
                guard let part = choice.shade?.part,
                    case .success(let outlines) = areas.outlines(for: part)
                else { continue }
                for outline in outlines {
                    let stored = Self.stored(outline, upright: upright, orientation: orientation)
                    picture = painting(picture, inside: stored, with: choice)
                }
            }
        }
        return picture
    }

    /// The picture with one shade on one outline, measured on this picture's own pixels.
    func painting(
        _ picture: CIImage, inside outline: MakeupOutline, with choice: MakeupChoice
    ) -> CIImage {
        let extent = picture.extent
        let size = PixelSize(width: Int(extent.width), height: Int(extent.height))
        guard let colours = Self.patchColours, let area = outline.pixelBounds(on: size) else {
            return picture
        }
        // Core Image counts from the bottom left, the outline from the top left.
        let bounds = CGRect(
            x: extent.minX + CGFloat(area.x),
            y: extent.minY + CGFloat(size.height - area.y - area.height),
            width: CGFloat(area.width), height: CGFloat(area.height))
        let patch = MakeupPatch(area: area, pixels: pixels(of: picture, in: bounds, colours))
        guard
            case .success(let painted) = MakeupPainter.painting(
                patch, inside: outline, with: choice)
        else { return picture }
        let mask = painted.mask.weights.flatMap { weight -> [Float] in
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

    /// The outline moved from the upright photo onto pixels turned by `orientation`.
    static func stored(
        _ outline: MakeupOutline, upright: PixelSize, orientation: CGImagePropertyOrientation
    ) -> MakeupOutline {
        let stored =
            orientation.isSideways
            ? PixelSize(width: upright.height, height: upright.width) : upright
        func move(_ points: [PixelPoint]) -> [PixelPoint] {
            points.map { point in
                let upright = Area(
                    x: point.x / Double(upright.width), y: point.y / Double(upright.height),
                    width: 0, height: 0)
                let moved = StoredArea.of(upright, orientation: orientation)
                return PixelPoint(
                    x: moved.x * Double(stored.width), y: moved.y * Double(stored.height))
            }
        }
        return MakeupOutline(
            edge: move(outline.edge), holes: outline.holes.map(move),
            softEdge: outline.softEdge)
    }
}
