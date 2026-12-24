/// What happens behind the people, or behind the main object in a photo without people.
public struct BackgroundEdit: Codable, Equatable, Sendable {
    /// Blur starts here, about as soft as a phone's portrait mode.
    public static let startBlur = 0.5

    /// At full strength, the blur reaches this share of the photo's longer side. Start value.
    public static let largestBlurShare = 0.02

    /// The chosen background, or nil to leave it as it is.
    public var choice: BackgroundChoice?

    /// How strongly the background is blurred, from 0 for sharp to 1, while Blur is chosen.
    public var blurStrength = BackgroundEdit.startBlur

    /// Creates a background that stays as it is.
    public init() {}

    /// Creates a background with the given choice.
    public init(choice: BackgroundChoice?) {
        self.choice = choice
    }

    /// True when the background looks different from the original.
    public var isVisible: Bool {
        switch choice {
        case nil: false
        case .blur: blurStrength > 0
        }
    }

    /// The blur's size as a share of the photo's longer side, or nil when nothing is blurred.
    public var blurShare: Double? {
        guard choice == .blur, blurStrength > 0 else { return nil }
        return blurStrength * Self.largestBlurShare
    }
}

/// The ways the background can change.
public enum BackgroundChoice: Codable, Hashable, Sendable {
    /// Soft, as if a large camera had focused on the person.
    case blur
}
