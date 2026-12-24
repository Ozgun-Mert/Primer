import CoreImage
import EditCore
import ImageIO

/// The renderer's part of removing objects: a removal takes long, so each size of picture
/// gets its removals worked out once.
extension Renderer {
    /// The picture with the removals, worked out once for each size and orientation.
    func removing(
        _ removals: [RemovedArea], from picture: CIImage, orientation: CGImagePropertyOrientation
    ) -> CIImage {
        let key = RemovalKey(
            width: Int(picture.extent.width), height: Int(picture.extent.height),
            orientation: orientation.rawValue, removals: removals)
        if let removed = removedPictures[key] { return removed }
        let removed = RemoveDrawing(context: context).applying(
            removals, to: picture, upright: uprightSize(of: picture, orientation),
            orientation: orientation)
        // Only the newest removals of each size are kept, so memory stays level.
        removedPictures = removedPictures.filter { $0.key.width != key.width }
        removedPictures[key] = removed
        return removed
    }
}

/// The picture size, its turn and the removals that a picture after its removals belongs to.
struct RemovalKey: Hashable {
    let width: Int
    let height: Int
    let orientation: UInt32
    let removals: [RemovedArea]
}
