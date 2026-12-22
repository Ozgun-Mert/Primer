/// A rectangle on the upright photo in whole pixels, measured from the top left corner.
public struct PixelRect: Codable, Equatable, Sendable {
    /// The left edge, in pixels from the left of the photo.
    public var x: Int

    /// The top edge, in pixels from the top of the photo.
    public var y: Int

    /// The width in pixels.
    public var width: Int

    /// The height in pixels.
    public var height: Int

    /// Creates a rectangle from its top left corner and its size, all in pixels.
    public init(x: Int, y: Int, width: Int, height: Int) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    /// The same rectangle as fractions of a photo of the given size, for the recipe.
    public func area(on photo: PixelSize) -> Area {
        Area(
            x: Double(x) / Double(photo.width),
            y: Double(y) / Double(photo.height),
            width: Double(width) / Double(photo.width),
            height: Double(height) / Double(photo.height)
        )
    }
}

extension Area {
    /// The area in whole pixels on a photo of the given size.
    ///
    /// The planner's rectangles are stored as fractions, and this turns them back into exactly
    /// the same pixels.
    public func pixels(on photo: PixelSize) -> PixelRect {
        PixelRect(
            x: Int((x * Double(photo.width)).rounded()),
            y: Int((y * Double(photo.height)).rounded()),
            width: Int((width * Double(photo.width)).rounded()),
            height: Int((height * Double(photo.height)).rounded())
        )
    }
}
