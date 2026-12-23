/// The parts of a face that makeup goes on.
public enum MakeupPart: String, Codable, CaseIterable, Sendable {
    case lips
    case cheeks
    case eyelids
    case eyeliner
    case eyebrows
}

/// One shade of makeup, such as a lipstick colour.
public struct MakeupShade: Hashable, Sendable, Identifiable {
    /// A name that never changes, kept in saved recipes.
    public let id: String

    /// Where the shade goes.
    public let part: MakeupPart

    /// The shade as screens show it, in sRGB.
    public let colour: RGBColour

    init(_ id: String, _ part: MakeupPart, hex: Int) {
        self.id = id
        self.part = part
        colour = RGBColour(hex: hex)
    }
}

/// One shade on one part, with how strongly it shows.
public struct MakeupChoice: Codable, Equatable, Sendable {
    /// Every shade starts here, which is subtle on every skin tone.
    public static let startStrength = 0.5

    /// The shade's `id`.
    public var shadeID: String

    /// From 0, which changes nothing, to 1, which is twice the start.
    public var strength: Double

    /// Creates a choice of shade, at its starting strength or the given one.
    public init(shadeID: String, strength: Double = MakeupChoice.startStrength) {
        self.shadeID = shadeID
        self.strength = strength
    }

    /// The shade, or nil if a later app version removed it.
    public var shade: MakeupShade? {
        MakeupShades.all.first { $0.id == shadeID }
    }
}

/// Every shade Primer offers. Each one is tested on all ten skin tones.
public enum MakeupShades {
    public static let all: [MakeupShade] = [
        MakeupShade("lips.rose", .lips, hex: 0xC4_687A),
        MakeupShade("lips.nude", .lips, hex: 0xB0_7A70),
        MakeupShade("lips.coral", .lips, hex: 0xE0_6A55),
        MakeupShade("lips.red", .lips, hex: 0xB3_122E),
        MakeupShade("lips.berry", .lips, hex: 0x8E_2F4F),
        MakeupShade("lips.plum", .lips, hex: 0x6E_2A47),
        MakeupShade("cheeks.peach", .cheeks, hex: 0xF0_A38A),
        MakeupShade("cheeks.pink", .cheeks, hex: 0xE8_899A),
        MakeupShade("cheeks.rose", .cheeks, hex: 0xC9_707A),
        MakeupShade("cheeks.bronze", .cheeks, hex: 0xB0_7050),
        MakeupShade("eyelids.taupe", .eyelids, hex: 0x8C_7468),
        MakeupShade("eyelids.brown", .eyelids, hex: 0x6B_4A3A),
        MakeupShade("eyelids.gold", .eyelids, hex: 0xC1_9A55),
        MakeupShade("eyelids.plum", .eyelids, hex: 0x6E_4A6B),
        MakeupShade("eyelids.smoky", .eyelids, hex: 0x4A_4548),
        MakeupShade("eyeliner.black", .eyeliner, hex: 0x1E_1B1A),
        MakeupShade("eyeliner.brown", .eyeliner, hex: 0x4A_3226),
        MakeupShade("eyebrows.softBrown", .eyebrows, hex: 0x7A_5C46),
        MakeupShade("eyebrows.brown", .eyebrows, hex: 0x55_3B2C),
        MakeupShade("eyebrows.darkBrown", .eyebrows, hex: 0x3A_2A22),
        MakeupShade("eyebrows.black", .eyebrows, hex: 0x22_1D1B),
    ]

    /// The shades for one part, in the order the screen shows them.
    public static func shades(for part: MakeupPart) -> [MakeupShade] {
        all.filter { $0.part == part }
    }
}
