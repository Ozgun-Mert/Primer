/// The makeup on every face of a photo.
public struct MakeupEdit: Codable, Equatable, Sendable {
    /// One entry for each face that has makeup.
    public var faces: [FaceMakeup] = []

    /// Creates makeup on no face.
    public init() {}

    /// Whether any face shows makeup.
    public var isVisible: Bool {
        faces.contains { face in face.choices.contains { $0.strength > 0 } }
    }

    /// The makeup of the face, or none yet.
    public subscript(face: FaceFindings) -> FaceMakeup {
        get { faces.first { $0.face == face } ?? FaceMakeup(face: face) }
        set {
            faces.removeAll { $0.face == face }
            if !newValue.choices.isEmpty { faces.append(newValue) }
        }
    }
}

/// The makeup on one face, with the points of that face, so that a saved recipe draws the
/// same way when the photo is opened again.
public struct FaceMakeup: Codable, Equatable, Sendable {
    /// The face's points.
    public var face: FaceFindings

    /// At most one shade for each part.
    public var choices: [MakeupChoice] = []

    /// The finished look the shades come from, or nil when they were chosen one by one.
    public var look: MakeupLookChoice?

    /// Creates a face without makeup.
    public init(face: FaceFindings) {
        self.face = face
    }

    /// The shade on a part, or nil for none.
    public subscript(part: MakeupPart) -> MakeupChoice? {
        get { choices.first { $0.shade?.part == part } }
        set {
            choices.removeAll { $0.shade?.part == part }
            if let newValue { choices.append(newValue) }
            // A part changed by hand makes the shades the user's own, no longer a look.
            look = nil
        }
    }
}

extension MakeupEdit {
    /// The strength of the shade on one part of one face, for a slider. Without a shade it reads
    /// 0 and ignores changes.
    public subscript(strength face: FaceFindings, part: MakeupPart) -> Double {
        get { self[face][part]?.strength ?? 0 }
        set { self[face][part]?.strength = newValue }
    }
}
