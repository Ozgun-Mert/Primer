/// Repairs and skin, teeth and eye retouching, drawn before makeup in the order of
/// docs/ARCHITECTURE.md, section 3.
public struct RetouchEdit: Codable, Equatable, Sendable {
    /// Spots to remove, in the order they were tapped.
    public var spots: [SpotFix] = []

    /// Creates retouching that changes nothing.
    public init() {}

    /// Whether any retouching changes the picture.
    public var isVisible: Bool {
        !spots.isEmpty
    }
}

/// One spot to remove, such as a pimple: clean skin from next to it is copied over it.
public struct SpotFix: Codable, Equatable, Sendable {
    /// On a face, a spot is about this share of the face's width across. Start value.
    static let shareOfFace = 0.02

    /// Away from faces, a spot is about this share of the photo's shorter side. Start value.
    static let shareOfPhoto = 0.008

    /// The middle of the spot on the upright photo.
    public var centre: Position

    /// The spot's radius, as a share of the upright photo's width.
    public var radius: Double

    /// Creates a spot fix from its middle and radius.
    public init(centre: Position, radius: Double) {
        self.centre = centre
        self.radius = radius
    }

    /// The fix for a tapped spot, sized to the face it is on, or to the photo.
    public static func tapped(
        at position: Position, faces: [FaceFindings], photo: PixelSize
    ) -> SpotFix {
        let face = faces.first { face in
            position.x >= face.box.x && position.x <= face.box.x + face.box.width
                && position.y >= face.box.y && position.y <= face.box.y + face.box.height
        }
        let shorter = Double(min(photo.width, photo.height)) / Double(max(photo.width, 1))
        let radius = face.map { $0.box.width * shareOfFace } ?? shorter * shareOfPhoto
        return SpotFix(centre: position, radius: radius)
    }

    /// The spot in pixels on a photo of the given size: its middle and radius.
    public func pixels(on photo: PixelSize) -> (centre: PixelPoint, radius: Double) {
        (centre.pixels(on: photo), radius * Double(photo.width))
    }
}
