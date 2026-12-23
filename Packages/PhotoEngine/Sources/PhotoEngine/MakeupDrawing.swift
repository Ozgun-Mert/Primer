import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO

/// Draws makeup with the colour maths from EditCore, so that the photo gets exactly the numbers
/// the tests on all ten skin tones check.
///
/// For each area, `PatchDrawing` reads the pixels around it, `MakeupPainter` paints them, and
/// every pixel outside the area keeps its exact value.
struct MakeupDrawing {
    let context: CIContext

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
        let size = PixelSize(width: Int(picture.extent.width), height: Int(picture.extent.height))
        guard let area = outline.pixelBounds(on: size) else { return picture }
        return PatchDrawing(context: context).painting(picture, in: area) { patch in
            guard
                case .success(let painted) = MakeupPainter.painting(
                    patch, inside: outline, with: choice)
            else { return nil }
            return (painted.patch, painted.mask.weights)
        }
    }

    /// The outline moved from the upright photo onto pixels turned by `orientation`.
    static func stored(
        _ outline: MakeupOutline, upright: PixelSize, orientation: CGImagePropertyOrientation
    ) -> MakeupOutline {
        func move(_ points: [PixelPoint]) -> [PixelPoint] {
            points.map { StoredPoint.of($0, upright: upright, orientation: orientation) }
        }
        return MakeupOutline(
            edge: move(outline.edge), holes: outline.holes.map(move),
            softEdge: outline.softEdge)
    }
}
