import CoreGraphics
import EditCore
import Foundation
import ImageIO

/// Cuts an HDR gain map the same way as the photo, so its brightness still lines up.
///
/// A gain map is a smaller grey or colour picture stored next to the photo, with the camera's
/// pixel order.
enum GainMapCrop {
    /// The gain map's description and pixels, cut to an area of the stored pixels.
    /// Returns nil for a kind of gain map that can't be cut, which is then left out.
    static func cropped(_ info: CFDictionary, to stored: Area) -> CFDictionary? {
        guard var details = info as? [CFString: Any],
            let bytes = details[kCGImageAuxiliaryDataInfoData] as? Data,
            var layout = details[kCGImageAuxiliaryDataInfoDataDescription] as? [String: Any],
            let width = layout["Width"] as? Int,
            let height = layout["Height"] as? Int,
            let bytesPerRow = layout["BytesPerRow"] as? Int,
            width > 0, height > 0
        else { return nil }
        // The rows may be padded, but never by a whole pixel per pixel.
        let bytesPerPixel = bytesPerRow / width
        guard bytesPerPixel == 1 || bytesPerPixel == 3 else { return nil }
        let rect = stored.pixels(on: PixelSize(width: width, height: height))
        guard rect.width > 0, rect.height > 0, rect.x + rect.width <= width,
            rect.y + rect.height <= height
        else { return nil }

        var cut = Data(capacity: rect.width * rect.height * bytesPerPixel)
        for row in rect.y..<(rect.y + rect.height) {
            let start = row * bytesPerRow + rect.x * bytesPerPixel
            cut.append(bytes.subdata(in: start..<(start + rect.width * bytesPerPixel)))
        }
        layout["Width"] = rect.width
        layout["Height"] = rect.height
        layout["BytesPerRow"] = rect.width * bytesPerPixel
        details[kCGImageAuxiliaryDataInfoData] = cut
        details[kCGImageAuxiliaryDataInfoDataDescription] = layout
        return details as CFDictionary
    }
}
