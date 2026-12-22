/// The shapes on the crop screen, named the way people know them from social media.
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
    /// The photo's own shape.
    case original

    /// The shapes for social media, in the order the crop screen shows them.
    public static let socialMedia: [CropChoice] = [
        .post, .grid, .square, .story, .videoCover, .profilePicture,
    ]

    /// The shape to crop to, for a photo of the given size.
    public func shape(for photo: PixelSize) -> CropShape {
        switch self {
        case .post:
            CropShape(width: 4, height: 5)
        case .grid:
            CropShape(width: 3, height: 4)
        case .square, .profilePicture:
            CropShape(width: 1, height: 1)
        case .story:
            CropShape(width: 9, height: 16)
        case .videoCover:
            CropShape(width: 16, height: 9)
        case .original:
            CropShape(width: photo.width, height: photo.height)
        }
    }
}
