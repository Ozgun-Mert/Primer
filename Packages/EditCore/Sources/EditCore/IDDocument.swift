/// The ID photos Primer makes, each with its official size and head position.
///
/// Every number comes from the official source named in docs/SPEC.md. Only documents with an
/// official head position are listed.
public enum IDDocument: String, Codable, CaseIterable, Sendable {
    /// A printed UK passport photo: 35 × 45 mm, 29 to 34 mm from crown to chin.
    case ukPassport
    /// A Schengen visa photo: 35 × 45 mm, at least 13 mm from the eyes to the chin.
    case schengenVisa
    /// A US passport photo: 2 × 2 inches, 25 to 35 mm from the chin to the top of the head.
    case usPassport

    /// Saved ID photos have this many pixels per inch, which photo shops print sharply.
    public static let pixelsPerInch = 600.0

    private static let millimetresPerInch = 25.4

    /// Above the head stays this share of the room that the head leaves free, the rest below.
    static let shareOfRoomAboveHead = 0.4

    /// The eyes sit about halfway between the top of the head and the chin.
    static let eyesInHead = 0.5

    /// The width of the photo in millimetres.
    public var width: Double {
        switch self {
        case .ukPassport, .schengenVisa: 35
        case .usPassport: 50.8
        }
    }

    /// The height of the photo in millimetres.
    public var height: Double {
        switch self {
        case .ukPassport, .schengenVisa: 45
        case .usPassport: 50.8
        }
    }

    /// The height Primer aims for from the top of the head to the chin, in millimetres: the
    /// middle of the allowed range, or safely above a minimum.
    public var headHeight: Double {
        switch self {
        case .ukPassport: (29 + 34) / 2
        // At least 13 mm from eyes to chin. 16 mm leaves room for a slightly lower chin.
        case .schengenVisa: 16 / Self.eyesInHead
        case .usPassport: (25 + 35) / 2
        }
    }

    /// The photo's shape.
    public var shape: CropShape {
        CropShape(width: Int(width * 10), height: Int(height * 10))
    }

    /// The exact size of the saved photo in pixels.
    public var pixelSize: PixelSize {
        PixelSize(
            width: Self.pixels(forMillimetres: width), height: Self.pixels(forMillimetres: height))
    }

    /// Where the head belongs, as fractions of the photo: the top of the head and the chin.
    public var headOutline: (crown: Double, chin: Double) {
        let room = height - headHeight
        let crown = room * Self.shareOfRoomAboveHead
        return (crown / height, (crown + headHeight) / height)
    }

    private static func pixels(forMillimetres length: Double) -> Int {
        Int((length / millimetresPerInch * pixelsPerInch).rounded())
    }
}
