/// What smart crop suggests for one photo and one shape.
public struct CropPlan: Equatable, Sendable {
    /// The part of the upright photo to keep, in whole pixels.
    public var rect: PixelRect

    /// The side where Fill background would add space, or nil when the person fits without.
    ///
    /// It is set when the person stands so close to the edge that centring them would cut off
    /// too much of the photo.
    public var fillBackgroundSide: CropSide?

    /// Creates a plan from the rectangle to keep and the side that needs more background.
    public init(rect: PixelRect, fillBackgroundSide: CropSide? = nil) {
        self.rect = rect
        self.fillBackgroundSide = fillBackgroundSide
    }
}

/// The left or right edge of a photo.
public enum CropSide: String, Codable, Sendable {
    case left
    case right
}
