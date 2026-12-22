import CoreGraphics
import EditCore

/// Turns an area of the upright photo into the same area of the pixels as the camera stored
/// them, which are often turned or mirrored.
///
/// The recipe measures on the upright photo, but saving keeps the camera's pixel order and its
/// orientation entry, so that the photo details stay as they were.
enum StoredArea {
    /// The area on the stored pixels that shows the given part of the upright photo.
    static func of(_ upright: Area, orientation: CGImagePropertyOrientation) -> Area {
        let left = upright.x
        let top = upright.y
        let right = 1 - upright.x - upright.width
        let bottom = 1 - upright.y - upright.height
        let width = upright.width
        let height = upright.height
        switch orientation {
        case .up:
            return upright
        case .upMirrored:
            return Area(x: right, y: top, width: width, height: height)
        case .down:
            return Area(x: right, y: bottom, width: width, height: height)
        case .downMirrored:
            return Area(x: left, y: bottom, width: width, height: height)
        case .leftMirrored:
            return Area(x: top, y: left, width: height, height: width)
        case .right:
            return Area(x: top, y: right, width: height, height: width)
        case .rightMirrored:
            return Area(x: bottom, y: right, width: height, height: width)
        case .left:
            return Area(x: bottom, y: left, width: height, height: width)
        @unknown default:
            return upright
        }
    }
}
