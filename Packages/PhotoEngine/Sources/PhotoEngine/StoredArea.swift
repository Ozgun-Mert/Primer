import CoreGraphics
import EditCore
import ImageIO

/// Turns an area of the upright photo into the same area of the pixels as the camera stored
/// them, which are often turned or mirrored.
///
/// The recipe measures on the upright photo, but saving keeps the camera's pixel order and its
/// orientation entry, so that the photo details stay as they were.
enum StoredArea {
    /// The area on the stored pixels that shows the given part of the upright photo.
    static func of(_ upright: Area, orientation: CGImagePropertyOrientation) -> Area {
        switch orientation {
        case .leftMirrored, .right, .rightMirrored, .left:
            sideways(upright, orientation: orientation)
        default:
            standing(upright, orientation: orientation)
        }
    }

    /// The four orientations that only mirror or turn by half, so width stays width.
    private static func standing(_ area: Area, orientation: CGImagePropertyOrientation) -> Area {
        let right = 1 - area.x - area.width
        let bottom = 1 - area.y - area.height
        switch orientation {
        case .upMirrored:
            return Area(x: right, y: area.y, width: area.width, height: area.height)
        case .down:
            return Area(x: right, y: bottom, width: area.width, height: area.height)
        case .downMirrored:
            return Area(x: area.x, y: bottom, width: area.width, height: area.height)
        default:
            return area
        }
    }

    /// The four orientations that turn by a quarter, so width and height swap.
    private static func sideways(_ area: Area, orientation: CGImagePropertyOrientation) -> Area {
        let right = 1 - area.x - area.width
        let bottom = 1 - area.y - area.height
        switch orientation {
        case .right:
            return Area(x: area.y, y: right, width: area.height, height: area.width)
        case .rightMirrored:
            return Area(x: bottom, y: right, width: area.height, height: area.width)
        case .left:
            return Area(x: bottom, y: area.x, width: area.height, height: area.width)
        default:
            return Area(x: area.y, y: area.x, width: area.height, height: area.width)
        }
    }
}

extension CGImagePropertyOrientation {
    /// Whether the orientation turns the photo by a quarter, so width and height swap.
    var isSideways: Bool {
        [.left, .leftMirrored, .right, .rightMirrored].contains(self)
    }
}
