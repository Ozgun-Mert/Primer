/// The four light sliders. Zero is the middle position of a slider and changes nothing.
///
/// Each slider goes from -1 to 1. The numbers that turn a slider position into a change of the
/// picture live here, so they are tested on Linux, and `Renderer` only applies them.
public struct LightEdit: Codable, Equatable, Sendable {
    /// Where every slider can go.
    public static let range = -1.0...1.0

    /// A slider at either end makes the picture this many stops lighter or darker.
    static let largestStops = 1.0

    /// A slider at either end changes the contrast by this share.
    static let largestContrastChange = 0.5

    /// A slider at either end makes red this much stronger and blue this much weaker, or the
    /// other way round. Small, because people notice a colour cast quickly.
    static let largestWarmthChange = 0.12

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

    /// Creates light settings from the four slider positions.
    public init(brightness: Double, contrast: Double, warmth: Double, colour: Double) {
        self.brightness = brightness
        self.contrast = contrast
        self.warmth = warmth
        self.colour = colour
    }

    /// True when every slider is in the middle.
    public var isUnchanged: Bool {
        self == LightEdit()
    }

    /// Both settings together, as when Auto and the user's own sliders both change the light.
    /// Each slider stays within its range.
    public func adding(_ other: LightEdit) -> LightEdit {
        LightEdit(
            brightness: Self.limited(brightness + other.brightness),
            contrast: Self.limited(contrast + other.contrast),
            warmth: Self.limited(warmth + other.warmth),
            colour: Self.limited(colour + other.colour)
        )
    }

    /// How many stops lighter the picture gets. Negative makes it darker.
    public var exposureStops: Double {
        brightness * Self.largestStops
    }

    /// The factor for the distance of every tone from the middle grey.
    public var contrastFactor: Double {
        1 + contrast * Self.largestContrastChange
    }

    /// The factors for red and blue. Green stays, so the picture keeps its brightness.
    public var warmthFactors: (red: Double, blue: Double) {
        let change = warmth * Self.largestWarmthChange
        return (1 + change, 1 - change)
    }

    /// How much stronger the colours get, from -1 to 1. Colours that are already strong, such
    /// as skin, change least, so every skin tone stays natural.
    public var vibrance: Double {
        colour
    }

    private static func limited(_ value: Double) -> Double {
        min(max(value, range.lowerBound), range.upperBound)
    }
}
