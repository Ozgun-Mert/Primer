/// A rectangle on a photo, as fractions of its width and height, measured from the top left corner.
public struct Area: Codable, Equatable, Sendable {
    /// The left edge, from 0 at the left of the photo to 1 at the right.
    public var x: Double

    /// The top edge, from 0 at the top of the photo to 1 at the bottom.
    public var y: Double

    /// The width, as a fraction of the photo's width.
    public var width: Double

    /// The height, as a fraction of the photo's height.
    public var height: Double

    /// Creates an area from its top left corner and its size, all as fractions of the photo.
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}
