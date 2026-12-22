/// The four light sliders. Zero is the middle position of a slider and changes nothing.
///
/// How far each slider goes, and what it does to the picture, comes with task 4.2.
public struct LightEdit: Codable, Equatable, Sendable {
    /// Makes the whole picture lighter or darker.
    public var brightness = 0.0

    /// Makes the difference between light and dark parts larger or smaller.
    public var contrast = 0.0

    /// Moves the colours towards orange or towards blue.
    public var warmth = 0.0

    /// Makes the colours stronger or paler.
    public var colour = 0.0

    /// Creates light settings that change nothing.
    public init() {}
}
