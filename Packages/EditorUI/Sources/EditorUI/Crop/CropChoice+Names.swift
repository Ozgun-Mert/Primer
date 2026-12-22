import EditCore
import SwiftUI

extension CropChoice {
    /// The shape's everyday name on its button.
    var name: LocalizedStringKey {
        switch self {
        case .post: "Post"
        case .grid: "Grid"
        case .square: "Square"
        case .story: "Story"
        case .videoCover: "Video cover"
        case .profilePicture: "Profile picture"
        case .original: "Original shape"
        }
    }

    /// The ratio under the name, such as 9:16, or nil when the name says it all.
    var ratio: String? {
        switch self {
        case .post: "4:5"
        case .grid: "3:4"
        case .story: "9:16"
        case .videoCover: "16:9"
        case .square, .profilePicture, .original: nil
        }
    }
}
