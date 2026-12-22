/// The width and height of a photo in whole pixels, once it is upright.
public struct PixelSize: Codable, Hashable, Sendable {
    /// The number of pixels from left to right.
    public var width: Int

    /// The number of pixels from top to bottom.
    public var height: Int

    /// Creates a size from its width and height in pixels.
    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}
