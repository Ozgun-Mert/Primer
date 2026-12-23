/// A finished look: shades on several parts that go together, with one strength for all.
public struct MakeupLook: Hashable, Sendable, Identifiable {
    /// The look's strength when it is chosen, which keeps every part subtle.
    public static let startStrength = 0.5

    /// A name that never changes, kept in saved recipes.
    public let id: String

    /// The shades, each at its strength when the look is at its start strength.
    public let parts: [MakeupChoice]

    init(_ id: String, _ parts: [MakeupChoice]) {
        self.id = id
        self.parts = parts
    }

    /// The shades at the given look strength, from 0 to 1. Each part grows in step with the
    /// others, and none goes past full strength.
    public func choices(at strength: Double) -> [MakeupChoice] {
        parts.map { part in
            let scaled = part.strength * strength / Self.startStrength
            return MakeupChoice(shadeID: part.shadeID, strength: min(max(scaled, 0), 1))
        }
    }
}

/// The six finished looks, from Natural to Bold.
public enum MakeupLooks {
    public static let all: [MakeupLook] = [
        MakeupLook(
            "natural",
            [
                choice("lips.nude", 0.3), choice("cheeks.peach", 0.25),
                choice("eyebrows.softBrown", 0.3),
            ]
        ),
        MakeupLook(
            "soft",
            [choice("lips.rose", 0.4), choice("cheeks.pink", 0.35), choice("eyelids.taupe", 0.3)]),
        MakeupLook(
            "fresh",
            [choice("lips.coral", 0.4), choice("cheeks.peach", 0.4), choice("eyeliner.brown", 0.3)]
        ),
        MakeupLook(
            "glam",
            [
                choice("lips.berry", 0.45), choice("cheeks.rose", 0.35),
                choice("eyelids.gold", 0.4),
                choice("eyeliner.black", 0.4),
            ]),
        MakeupLook(
            "evening",
            [
                choice("lips.plum", 0.45), choice("cheeks.bronze", 0.35),
                choice("eyelids.plum", 0.45), choice("eyeliner.black", 0.45),
                choice("eyebrows.darkBrown", 0.4),
            ]),
        MakeupLook(
            "bold",
            [
                choice("lips.red", 0.5), choice("cheeks.rose", 0.45), choice("eyelids.smoky", 0.5),
                choice("eyeliner.black", 0.5), choice("eyebrows.darkBrown", 0.45),
            ]),
    ]

    private static func choice(_ shadeID: String, _ strength: Double) -> MakeupChoice {
        MakeupChoice(shadeID: shadeID, strength: strength)
    }
}

/// A chosen look and its strength.
public struct MakeupLookChoice: Codable, Equatable, Sendable {
    /// The look's `id`.
    public var lookID: String

    /// From 0 to 1, where the start is `MakeupLook.startStrength`.
    public var strength: Double

    /// The look, or nil if a later app version removed it.
    public var look: MakeupLook? {
        MakeupLooks.all.first { $0.id == lookID }
    }
}

extension FaceMakeup {
    /// Puts a finished look on the face in place of its shades, or takes it off with nil.
    public mutating func apply(_ look: MakeupLook?, strength: Double = MakeupLook.startStrength) {
        guard let look else {
            self.look = nil
            choices = []
            return
        }
        self.look = MakeupLookChoice(lookID: look.id, strength: strength)
        choices = look.choices(at: strength)
    }
}

extension MakeupEdit {
    /// The strength of the face's finished look, for its one slider. Without a look it reads 0
    /// and ignores changes.
    public subscript(lookStrength face: FaceFindings) -> Double {
        get { self[face].look?.strength ?? 0 }
        set {
            var makeup = self[face]
            guard let look = makeup.look?.look else { return }
            makeup.apply(look, strength: newValue)
            self[face] = makeup
        }
    }
}
