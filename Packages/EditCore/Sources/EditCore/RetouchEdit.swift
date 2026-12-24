/// Repairs and skin, teeth and eye retouching, drawn before makeup in the order of
/// docs/ARCHITECTURE.md, section 3.
public struct RetouchEdit: Codable, Equatable, Sendable {
    /// Spots to remove, in the order they were tapped.
    public var spots: [SpotFix] = []

    /// One entry for each face with skin, teeth or eye retouching.
    public var faces: [FaceRetouch] = []

    /// Creates retouching that changes nothing.
    public init() {}

    /// Whether any retouching changes the picture.
    public var isVisible: Bool {
        !spots.isEmpty || faces.contains(where: \.isVisible)
    }

    /// The retouching of the face, or none yet.
    public subscript(face: FaceFindings) -> FaceRetouch {
        get { faces.first { $0.face == face } ?? FaceRetouch(face: face) }
        set {
            faces.removeAll { $0.face == face }
            if newValue.isVisible { faces.append(newValue) }
        }
    }
}

/// Skin, teeth and eye retouching on one face, with the points of that face. Each amount runs
/// from 0, which changes nothing, to 1, the most that still looks natural.
public struct FaceRetouch: Codable, Equatable, Sendable {
    /// The face's points.
    public var face: FaceFindings

    /// How much the broad colour of the skin is evened out.
    public var evenSkin = 0.0

    /// How much the area under the eyes moves towards the cheek's colour.
    public var darkCircles = 0.0

    /// How much whiter the teeth get.
    public var whitenTeeth = 0.0

    /// How much brighter the eyes get.
    public var brightenEyes = 0.0

    /// Whether red eyes from a flash are fixed.
    public var fixRedEyes = false

    /// The start of the Whiten teeth and Brighten eyes buttons, which look natural on most faces.
    public static let startAmount = 0.5

    /// Creates a face without retouching.
    public init(face: FaceFindings) {
        self.face = face
    }

    /// Opens a saved recipe, also one from before a setting existed.
    public init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        face = try saved.decode(FaceFindings.self, forKey: .face)
        evenSkin = try saved.decodeIfPresent(Double.self, forKey: .evenSkin) ?? 0
        darkCircles = try saved.decodeIfPresent(Double.self, forKey: .darkCircles) ?? 0
        whitenTeeth = try saved.decodeIfPresent(Double.self, forKey: .whitenTeeth) ?? 0
        brightenEyes = try saved.decodeIfPresent(Double.self, forKey: .brightenEyes) ?? 0
        fixRedEyes = try saved.decodeIfPresent(Bool.self, forKey: .fixRedEyes) ?? false
    }

    /// Whether anything on this face changes.
    public var isVisible: Bool {
        evenSkin > 0 || darkCircles > 0 || whitenTeeth > 0 || brightenEyes > 0 || fixRedEyes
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
