import CoreGraphics
import EditCore

/// What the open crop tool shows and knows, besides the recipe.
struct CropSession {
    /// The whole photo, uncropped, so the frame can be moved over all of it.
    var wholePicture: CGImage?

    /// Vision looking for people, which starts when the crop tool opens for the first time.
    var search: Task<PhotoFindings, Never>?

    /// The middle of each face Vision found, so VoiceOver can offer to centre each person.
    var faceMiddles: [Position] = []

    /// What went wrong with the last ID photo, if anything.
    var idPhotoProblem: IDPhotoProblem?

    /// The crop that Fill background would give, reaching past the photo's edge, when the
    /// person stands too close to the edge to be put in the middle without it.
    var filledArea: Area?
}

/// Why an ID photo can't be made as the document asks.
enum IDPhotoProblem {
    /// Vision found no face, so the head can't be placed.
    case noFace
    /// The head is too large for the photo, because the camera was too close.
    case tooClose
}
