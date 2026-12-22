import CoreGraphics
import Foundation
import ImageIO

/// What a photo file says about itself, read without decoding its pixels.
public struct PhotoHeader: Equatable, Sendable {
    /// Which way the camera was held, so the photo can be turned upright.
    public let orientation: CGImagePropertyOrientation

    /// The width of the photo in pixels once it is upright.
    public let uprightWidth: Int

    /// The height of the photo in pixels once it is upright.
    public let uprightHeight: Int

    /// Reads the header of a photo file. Returns nil if the data isn't a photo.
    public init?(of photo: Data) {
        guard let source = CGImageSourceCreateWithData(photo as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        let rawOrientation = properties[kCGImagePropertyOrientation] as? UInt32 ?? 1
        orientation = CGImagePropertyOrientation(rawValue: rawOrientation) ?? .up
        // These four orientations turn the photo by a quarter, so width and height swap.
        let sideways: [CGImagePropertyOrientation] = [.left, .leftMirrored, .right, .rightMirrored]
        let isTurnedSideways = sideways.contains(orientation)
        uprightWidth = isTurnedSideways ? height : width
        uprightHeight = isTurnedSideways ? width : height
    }
}
