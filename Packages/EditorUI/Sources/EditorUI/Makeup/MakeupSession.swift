import EditCore

/// What the open makeup tool shows, besides the recipe.
struct MakeupSession {
    /// The face that the makeup goes on, or nil before a face is found.
    var face: FaceFindings?

    /// How many faces Vision found, so the panel can say that tapping chooses one.
    var faceCount = 0

    /// The row of shades that is open.
    var section = MakeupSection.part(.lips)

    /// True once Vision has looked and found no face.
    var foundNoFace = false
}

/// The rows of the makeup tool, one for each part.
enum MakeupSection: Hashable, CaseIterable {
    case part(MakeupPart)

    static var allCases: [MakeupSection] {
        MakeupPart.allCases.map { .part($0) }
    }
}
