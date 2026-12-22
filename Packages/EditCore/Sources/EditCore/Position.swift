/// A point on a photo, as fractions of its width and height, measured from the top left corner.
///
/// Fractions fit every size of the same photo, so the small preview and the full-size picture
/// share the same positions.
public struct Position: Codable, Equatable, Sendable {
    /// 0 is the left edge of the photo and 1 the right edge.
    public var x: Double

    /// 0 is the top edge of the photo and 1 the bottom edge.
    public var y: Double

    /// Creates a position from fractions of the photo's width and height.
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}
