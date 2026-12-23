import EditCore
import SwiftUI

extension MakeupPart {
    /// The part's everyday name, which is also the name of its row of shades.
    var name: LocalizedStringKey {
        switch self {
        case .lips: "Lipstick"
        case .cheeks: "Blush"
        case .eyelids: "Eyeshadow"
        case .eyeliner: "Eyeliner"
        case .eyebrows: "Eyebrows"
        }
    }
}

extension MakeupShade {
    /// The shade's name, so nobody has to rely on seeing its colour.
    var name: LocalizedStringKey {
        LocalizedStringKey(Self.names[id] ?? "None")
    }

    /// The English names, which are also the keys of the String Catalog.
    private static let names: [String: String] = [
        "lips.rose": "Rose", "lips.nude": "Nude", "lips.coral": "Coral", "lips.red": "Red",
        "lips.berry": "Berry", "lips.plum": "Plum",
        "cheeks.peach": "Peach", "cheeks.pink": "Pink", "cheeks.rose": "Rose",
        "cheeks.bronze": "Bronze",
        "eyelids.taupe": "Taupe", "eyelids.brown": "Brown", "eyelids.gold": "Gold",
        "eyelids.plum": "Plum", "eyelids.smoky": "Smoky grey",
        "eyeliner.black": "Black", "eyeliner.brown": "Brown",
        "eyebrows.softBrown": "Soft brown", "eyebrows.brown": "Brown",
        "eyebrows.darkBrown": "Dark brown", "eyebrows.black": "Black",
    ]

    /// The shade as SwiftUI draws it.
    var swatch: Color {
        Color(.sRGB, red: colour.red, green: colour.green, blue: colour.blue)
    }
}

extension MakeupProblem {
    /// What the screen says instead of painting in the wrong place.
    var explanation: LocalizedStringKey {
        switch self {
        case .turnedAway: "This face is turned too far to the side for makeup."
        case .partNotFound, .covered: "Primer can't see this part clearly. It may be covered."
        }
    }
}
