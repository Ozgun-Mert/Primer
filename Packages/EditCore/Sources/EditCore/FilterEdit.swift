/// One of the eight filters, with how strongly it shows.
public struct FilterEdit: Codable, Equatable, Sendable {
    /// A filter starts here, subtle enough to look natural.
    public static let startStrength = 0.6

    /// Which filter.
    public var look: FilterLook

    /// From 0, which changes nothing at all, to 1 for the full filter.
    public var strength: Double

    /// Creates a filter at its starting strength, or at the given one.
    public init(look: FilterLook, strength: Double = FilterEdit.startStrength) {
        self.look = look
        self.strength = strength
    }

    /// True when the filter shows at all.
    public var isVisible: Bool {
        strength > 0
    }
}

/// The eight filters, built on Apple's own photo effects.
public enum FilterLook: String, Codable, CaseIterable, Sendable {
    case vivid
    case faded
    case retro
    case warm
    case cool
    case blackAndWhite
    case strongBlackAndWhite
    case silver
}
