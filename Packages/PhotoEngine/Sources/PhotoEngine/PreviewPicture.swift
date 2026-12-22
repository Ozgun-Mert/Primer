import CoreGraphics
import Foundation
import ImageIO

/// A small upright copy of a photo, for showing it on screen.
///
/// Only the screen uses it. Saving always draws from the full-size original.
public enum PreviewPicture {
    /// The photo turned upright, with its longest side at most `longestSide` pixels.
    /// Returns nil if the data isn't a photo.
    public static func upright(of photo: Data, longestSide: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(photo as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longestSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
