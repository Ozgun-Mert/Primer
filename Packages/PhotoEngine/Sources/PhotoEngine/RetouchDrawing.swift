import CoreGraphics
import CoreImage
import EditCore
import ImageIO

/// Draws removed spots and skin, teeth and eye retouching with EditCore's maths, through
/// `PatchDrawing`, so every pixel outside the changed areas keeps its exact value.
struct RetouchDrawing {
    let context: CIContext

    /// The picture with every spot removed, in the order they were tapped, then each face's
    /// skin, teeth and eyes retouched.
    ///
    /// The recipe measures on the upright photo, `upright` is its size, and `orientation` says
    /// how this picture's pixels are turned from upright.
    func applying(
        _ retouch: RetouchEdit, to picture: CIImage, upright: PixelSize,
        orientation: CGImagePropertyOrientation
    ) -> CIImage {
        var picture = picture
        let stored = PixelSize(width: Int(picture.extent.width), height: Int(picture.extent.height))
        for spot in retouch.spots {
            let (centre, radius) = spot.pixels(on: upright)
            let storedCentre = StoredPoint.of(centre, upright: upright, orientation: orientation)
            picture = removing(spotAt: storedCentre, radius: radius, from: picture, size: stored)
        }
        for face in retouch.faces {
            let areas = SkinAreas(face: face.face, photo: upright)
            let place = Placement(upright: upright, orientation: orientation, stored: stored)
            picture = FaceRetouchDrawing(context: context, areas: areas, place: place)
                .applying(face, to: picture)
        }
        return picture
    }

    private func removing(
        spotAt centre: PixelPoint, radius: Double, from picture: CIImage, size: PixelSize
    ) -> CIImage {
        let reach = radius * SpotRemover.reach
        let left = max(Int((centre.x - reach).rounded(.down)), 0)
        let top = max(Int((centre.y - reach).rounded(.down)), 0)
        let right = min(Int((centre.x + reach).rounded(.up)), size.width)
        let bottom = min(Int((centre.y + reach).rounded(.up)), size.height)
        guard right > left, bottom > top else { return picture }
        let area = PixelRect(x: left, y: top, width: right - left, height: bottom - top)
        return PatchDrawing(context: context).painting(picture, in: area) { patch in
            SpotRemover.removing(spotAt: centre, radius: radius, from: patch)
        }
    }
}

/// Moves points from the upright photo onto pixels turned the way the camera stored them.
enum StoredPoint {
    /// The point on pixels turned by `orientation` that shows the upright point.
    static func of(
        _ point: PixelPoint, upright: PixelSize, orientation: CGImagePropertyOrientation
    ) -> PixelPoint {
        let stored =
            orientation.isSideways
            ? PixelSize(width: upright.height, height: upright.width) : upright
        let share = Area(
            x: point.x / Double(upright.width), y: point.y / Double(upright.height), width: 0,
            height: 0)
        let moved = StoredArea.of(share, orientation: orientation)
        return PixelPoint(x: moved.x * Double(stored.width), y: moved.y * Double(stored.height))
    }
}
