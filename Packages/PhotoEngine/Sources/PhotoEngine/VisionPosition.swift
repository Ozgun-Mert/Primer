import CoreGraphics
import EditCore

/// The one place that converts Vision's positions into Primer's.
///
/// Vision measures from the bottom left corner, and gives face points as fractions of the face's
/// box. Primer measures from the top left corner of the whole photo. Keeping the conversion in
/// one function means no other code can get it wrong.
enum VisionPosition {
    /// The whole photo, as Vision describes it.
    static let wholePhoto = CGRect(x: 0, y: 0, width: 1, height: 1)

    /// Turns a Vision point, measured inside `box`, into a position on the photo.
    ///
    /// For face points, `box` is the face's box as Vision gives it. For everything else it is
    /// `wholePhoto`.
    static func photoPosition(of point: CGPoint, within box: CGRect) -> Position {
        let fromLeft = box.minX + point.x * box.width
        let fromBottom = box.minY + point.y * box.height
        return Position(x: Double(fromLeft), y: Double(1 - fromBottom))
    }

    /// Turns a Vision rectangle into an area on the photo, by converting two of its corners.
    static func photoArea(of rectangle: CGRect) -> Area {
        // Vision's top edge is its largest y, because its y grows upwards.
        let topLeft = photoPosition(
            of: CGPoint(x: rectangle.minX, y: rectangle.maxY), within: wholePhoto)
        let bottomRight = photoPosition(
            of: CGPoint(x: rectangle.maxX, y: rectangle.minY), within: wholePhoto)
        return Area(
            x: topLeft.x,
            y: topLeft.y,
            width: bottomRight.x - topLeft.x,
            height: bottomRight.y - topLeft.y
        )
    }
}
