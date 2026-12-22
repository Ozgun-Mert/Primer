/// The shape of a crop, as a ratio of whole numbers such as 9 to 16.
public struct CropShape: Codable, Equatable, Sendable {
    /// The width part of the ratio.
    public let width: Int

    /// The height part of the ratio.
    public let height: Int

    /// Creates a shape from a ratio. 1080 to 1920 becomes 9 to 16, the same shape.
    ///
    /// Ratios below 1 are raised to 1, so a shape always has a width and a height.
    public init(width: Int, height: Int) {
        let width = max(width, 1)
        let height = max(height, 1)
        let divisor = Self.greatestCommonDivisor(width, height)
        self.width = width / divisor
        self.height = height / divisor
    }

    /// The width divided by the height.
    public var widthPerHeight: Double {
        Double(width) / Double(height)
    }

    /// The same shape turned by a quarter, such as 3 to 2 instead of 2 to 3.
    public var turned: CropShape {
        CropShape(width: height, height: width)
    }

    /// True when the shape is wider than it is tall.
    public var isLandscape: Bool {
        width > height
    }

    /// The height in whole pixels that comes closest to this shape for the given width.
    public func height(forWidth pixels: Int) -> Int {
        Int((Double(pixels) / widthPerHeight).rounded())
    }

    private static func greatestCommonDivisor(_ first: Int, _ second: Int) -> Int {
        var first = first
        var second = second
        while second != 0 {
            (first, second) = (second, first % second)
        }
        return first
    }
}
