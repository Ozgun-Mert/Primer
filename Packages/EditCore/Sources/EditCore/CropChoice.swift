/// The shapes on the crop screen: social media, prints, wallpapers and the photo's own shape.
public enum CropChoice: Codable, Hashable, Sendable {
    /// An Instagram-style post, 4 to 5.
    case post
    /// The 3 to 4 tiles of a profile grid.
    case grid
    case square
    /// A full-screen story, 9 to 16.
    case story
    /// The 16 to 9 cover of a video.
    case videoCover
    /// A square that apps show as a circle.
    case profilePicture
    /// A paper print, turned the same way as the photo.
    case print(PrintSize)
    /// The exact shape of the screen of the device in use, given in pixels.
    case wallpaper(screen: PixelSize)
    /// An ID photo at the document's exact size, with retouching switched off.
    case idPhoto(IDDocument)
    /// The photo's own shape.
    case original

    /// The shapes for social media, in the order the crop screen shows them.
    public static let socialMedia: [CropChoice] = [
        .post, .grid, .square, .story, .videoCover, .profilePicture,
    ]

    /// The print sizes, from small to large.
    public static let prints: [CropChoice] = PrintSize.allCases.map { .print($0) }

    /// The ID photos.
    public static let idPhotos: [CropChoice] = IDDocument.allCases.map { .idPhoto($0) }

    /// The shape to crop to, for a photo of the given size.
    public func shape(for photo: PixelSize) -> CropShape {
        switch self {
        case .print(let size):
            size.shape(for: photo)
        case .wallpaper(let screen):
            CropShape(width: screen.width, height: screen.height)
        case .idPhoto(let document):
            document.shape
        case .original:
            CropShape(width: photo.width, height: photo.height)
        default:
            socialMediaShape
        }
    }

    /// The fixed shapes that social media apps use.
    private var socialMediaShape: CropShape {
        switch self {
        case .post:
            CropShape(width: 4, height: 5)
        case .grid:
            CropShape(width: 3, height: 4)
        case .story:
            CropShape(width: 9, height: 16)
        case .videoCover:
            CropShape(width: 16, height: 9)
        default:
            CropShape(width: 1, height: 1)
        }
    }
}
