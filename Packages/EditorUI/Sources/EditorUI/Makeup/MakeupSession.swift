import EditCore

/// What the open makeup tool shows, besides the recipe.
struct MakeupSession {
    /// The face that the makeup goes on, or nil before a face is found.
    var face: FaceFindings?

    /// How many faces Vision found, so the panel can say that tapping chooses one.
    var faceCount = 0

    /// The row of shades that is open: finished looks, or one part.
    var section = MakeupSection.looks

    /// True once Vision has looked and found no face.
    var foundNoFace = false
}

/// The rows of the makeup tool: finished looks first, then each part.
enum MakeupSection: Hashable, CaseIterable {
    case looks
    case part(MakeupPart)

    static var allCases: [MakeupSection] {
        [.looks] + MakeupPart.allCases.map { .part($0) }
    }
}
