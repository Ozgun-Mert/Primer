/// What smart crop suggests for one photo and one shape.
public struct CropPlan: Equatable, Sendable {
    /// The part of the upright photo to keep, in whole pixels.
    public var rect: PixelRect

    /// The side where Fill background would add space, or nil when the person fits without.
    ///
    /// It is set when the person stands so close to the edge that centring them would cut off
    /// too much of the photo.
    public var fillBackgroundSide: CropSide?

    /// With Fill background, the crop that puts the people in the middle, reaching past the
    /// photo's edge on `fillBackgroundSide`. Nil when the people fit without.
    public var filledRect: PixelRect?

    /// Creates a plan from the rectangle to keep and, if needed, the side that needs more
    /// background and the crop that reaches past it.
    public init(
        rect: PixelRect, fillBackgroundSide: CropSide? = nil, filledRect: PixelRect? = nil
    ) {
        self.rect = rect
        self.fillBackgroundSide = fillBackgroundSide
        self.filledRect = filledRect
    }
}

/// The left or right edge of a photo.
public enum CropSide: String, Codable, Sendable {
    case left
    case right
}
