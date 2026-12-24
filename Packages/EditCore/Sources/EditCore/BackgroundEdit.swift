import Foundation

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
        case .colour, .photo: true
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

    /// One plain colour.
    case colour(BackgroundColour)

    /// Another photo, kept next to the edit under this name.
    case photo(UUID)
}

/// The plain colours a background can have: calm ones that suit people and products.
public enum BackgroundColour: String, Codable, CaseIterable, Sendable {
    case white
    case lightGrey
    case cream
    case skyBlue
    case sageGreen
    case blushPink
    case charcoal
    case black

    /// The colour in sRGB, as the screen shows it.
    public var colour: RGBColour {
        switch self {
        case .white: RGBColour(hex: 0xFFFFFF)
        case .lightGrey: RGBColour(hex: 0xD9D9D9)
        case .cream: RGBColour(hex: 0xF3EBDD)
        case .skyBlue: RGBColour(hex: 0xA9CBE4)
        case .sageGreen: RGBColour(hex: 0xB7C8B0)
        case .blushPink: RGBColour(hex: 0xEBC8C4)
        case .charcoal: RGBColour(hex: 0x3A3A3C)
        case .black: RGBColour(hex: 0x000000)
        }
    }
}
