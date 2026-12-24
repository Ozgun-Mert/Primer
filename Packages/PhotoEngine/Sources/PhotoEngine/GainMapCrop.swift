import CoreGraphics
import EditCore
import Foundation
import ImageIO

/// Turns and cuts an HDR gain map the same way as the photo, and resizes it when the photo was
/// resized, so its brightness still lines up.
///
/// A gain map is a smaller grey or colour picture stored next to the photo, with the camera's
/// pixel order.
enum GainMapCrop {
    /// The gain map turned like the photo, cut to an area of the stored pixels and resized by
    /// the same factors. Returns nil for a kind of gain map that can't be cut, which is then
    /// left out.
    ///
    /// A changed background changes the gain map's background first, in the camera's pixels.
    static func fitted(
        _ info: CFDictionary, turn: Double, area stored: Area, scale: CGSize,
        background: GainMapBackground? = nil
    ) -> CFDictionary? {
        guard var details = info as? [CFString: Any],
            let bytes = details[kCGImageAuxiliaryDataInfoData] as? Data,
            var layout = details[kCGImageAuxiliaryDataInfoDataDescription] as? [String: Any],
            var unturned = GainMapPixels(bytes: bytes, layout: layout)
        else { return nil }
        if let background, let format = layout["PixelFormat"] as? UInt32,
            let channels = GainMapPixels.eightBitChannels(of: format)
        {
            unturned = unturned.changing(background, channels: channels)
        }
        let map = unturned.turned(by: turn)
        guard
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
