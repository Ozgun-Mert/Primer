import CoreGraphics
import CoreImage
import EditCore
import ImageIO

/// Draws the removals with EditCore's `ObjectRemover`, through `PatchDrawing`, so every pixel
/// outside a gap keeps its exact value.
struct RemoveDrawing {
    /// The search may copy from this far around the gap, as a share of the gap's size.
    static let searchRoom = 1.0

    let context: CIContext

    /// The picture with every removal, in the order they were circled. The recipe measures on
    /// the upright photo, `upright` is its size, and `orientation` says how this picture's
    /// pixels are turned from upright.
    func applying(
        _ removals: [RemovedArea], to picture: CIImage, upright: PixelSize,
        orientation: CGImagePropertyOrientation
    ) -> CIImage {
        var picture = picture
        let stored = PixelSize(width: Int(picture.extent.width), height: Int(picture.extent.height))
        for removal in removals {
            let uprightGap = removal.gap(on: upright)
            let gap = GapShape(
                points: uprightGap.points.map {
                    StoredPoint.of($0, upright: upright, orientation: orientation)
                },
                radius: uprightGap.radius)
            guard let region = Self.region(around: gap.bounds, on: stored) else { continue }
            picture = PatchDrawing(context: context).painting(picture, in: region) { patch in
                ObjectRemover.removing(gap: gap.mask(in: region), from: patch)
            }
        }
        return picture
    }

    /// The gap's rectangle with room around it to copy from, kept inside the picture.
    static func region(around gap: PixelRect, on picture: PixelSize) -> PixelRect? {
        let room = Int(Double(max(gap.width, gap.height)) * searchRoom)
        let left = max(gap.x - room, 0)
        let top = max(gap.y - room, 0)
        let right = min(gap.x + gap.width + room, picture.width)
        let bottom = min(gap.y + gap.height + room, picture.height)
        guard right > left, bottom > top else { return nil }
        return PixelRect(x: left, y: top, width: right - left, height: bottom - top)
    }
}
