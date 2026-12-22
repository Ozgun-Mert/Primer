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
}
