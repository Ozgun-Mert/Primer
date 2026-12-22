import CoreGraphics
import EditCore
import Foundation
import ImageIO

/// Cuts an HDR gain map the same way as the photo, and resizes it when the photo was resized,
/// so its brightness still lines up.
///
/// A gain map is a smaller grey or colour picture stored next to the photo, with the camera's
/// pixel order.
enum GainMapCrop {
    /// The gain map cut to an area of the stored pixels and resized by the same factors as
    /// the photo. Returns nil for a kind of gain map that can't be cut, which is then left out.
    static func cropped(_ info: CFDictionary, to stored: Area, scale: CGSize) -> CFDictionary? {
        guard var details = info as? [CFString: Any],
            let bytes = details[kCGImageAuxiliaryDataInfoData] as? Data,
            var layout = details[kCGImageAuxiliaryDataInfoDataDescription] as? [String: Any],
            let map = GainMapPixels(bytes: bytes, layout: layout),
            var cut = map.cut(
                to: stored.pixels(on: PixelSize(width: map.width, height: map.height)))
        else { return nil }
        let newWidth = max(Int((Double(cut.width) * scale.width).rounded()), 1)
        let newHeight = max(Int((Double(cut.height) * scale.height).rounded()), 1)
        if newWidth != cut.width || newHeight != cut.height {
            cut = cut.resized(width: newWidth, height: newHeight)
        }
        layout["Width"] = cut.width
        layout["Height"] = cut.height
        layout["BytesPerRow"] = cut.bytesPerRow
        details[kCGImageAuxiliaryDataInfoData] = cut.bytes
        details[kCGImageAuxiliaryDataInfoDataDescription] = layout
        return details as CFDictionary
    }
}
