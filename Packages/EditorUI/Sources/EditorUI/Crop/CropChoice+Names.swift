import EditCore
import SwiftUI

extension CropChoice {
    /// The shape's everyday name on its button.
    var name: LocalizedStringKey {
        switch self {
        case .print(let size): size.name
        case .wallpaper: "This screen"
        case .idPhoto(let document): document.name
        case .original: "Original shape"
        default: socialMediaName
        }
    }

    private var socialMediaName: LocalizedStringKey {
        switch self {
        case .post: "Post"
        case .grid: "Grid"
        case .story: "Story"
        case .videoCover: "Video cover"
        case .profilePicture: "Profile picture"
        default: "Square"
        }
    }

    /// The ratio under the name, such as 9:16, or nil when the name says it all.
    var ratio: String? {
        switch self {
        case .post: "4:5"
        case .grid: "3:4"
        case .story: "9:16"
        case .videoCover: "16:9"
        case .square, .profilePicture, .print, .wallpaper, .idPhoto, .original: nil
        }
    }
}

extension PrintSize {
    /// The size as photo shops write it.
    var name: LocalizedStringKey {
        switch self {
        case .tenByFifteen: "10 × 15 cm"
        case .thirteenByEighteen: "13 × 18 cm"
        case .twentyByThirty: "20 × 30 cm"
        case .a4: "A4"
        }
    }
}

extension IDDocument {
    /// The document's everyday name.
    var name: LocalizedStringKey {
        switch self {
        case .ukPassport: "UK passport"
        case .schengenVisa: "Schengen visa"
        case .usPassport: "US passport"
        }
    }
}
