import EditCore
import SwiftUI

/// The groups of shapes on the crop screen. Choosing a group shows its shapes.
enum CropGroup: CaseIterable, Hashable {
    case socialMedia
    case print
    case wallpaper
    case idPhoto

    /// The group's name on its button.
    var name: LocalizedStringKey {
        switch self {
        case .socialMedia: "Social media"
        case .print: "Print"
        case .wallpaper: "Wallpaper"
        case .idPhoto: "ID photo"
        }
    }

    /// The shapes in this group. The wallpaper needs the screen's size in pixels.
    func choices(screen: PixelSize?) -> [CropChoice] {
        switch self {
        case .socialMedia:
            CropChoice.socialMedia + [.original]
        case .print:
            CropChoice.prints
        case .wallpaper:
            screen.map { [.wallpaper(screen: $0)] } ?? []
        case .idPhoto:
            CropChoice.idPhotos
        }
    }

    /// The group a shape belongs to, so the chosen shape's group is open.
    init(of choice: CropChoice?) {
        switch choice {
        case .print: self = .print
        case .wallpaper: self = .wallpaper
        case .idPhoto: self = .idPhoto
        default: self = .socialMedia
        }
    }
}
