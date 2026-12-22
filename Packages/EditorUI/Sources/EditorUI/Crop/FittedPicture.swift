import CoreGraphics

/// Where a picture lands when it is shown as large as possible inside a space, keeping its
/// shape, in the middle.
enum FittedPicture {
    /// The picture's rectangle inside a space of the given size, in points.
    static func rect(of picture: CGSize, in space: CGSize) -> CGRect {
        guard picture.width > 0, picture.height > 0 else { return .zero }
        let scale = min(space.width / picture.width, space.height / picture.height)
        let size = CGSize(width: picture.width * scale, height: picture.height * scale)
        return CGRect(
            x: (space.width - size.width) / 2, y: (space.height - size.height) / 2,
            width: size.width, height: size.height)
    }
}
