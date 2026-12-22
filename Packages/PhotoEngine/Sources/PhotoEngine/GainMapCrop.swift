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
            let width = layout["Width"] as? Int,
            let height = layout["Height"] as? Int,
            let bytesPerRow = layout["BytesPerRow"] as? Int,
            width > 0, height > 0
        else { return nil }
        // The rows may be padded, but never by a whole pixel per pixel.
        let map = GainMapPixels(
            bytes: bytes, width: width, height: height, bytesPerRow: bytesPerRow)
        guard map.bytesPerPixel == 1 || map.bytesPerPixel == 3,
            var cut = map.cut(to: stored.pixels(on: PixelSize(width: width, height: height)))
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

/// The pixels of a gain map, row after row.
struct GainMapPixels {
    var bytes: Data
    var width: Int
    var height: Int
    var bytesPerRow: Int

    /// The rows may be padded, but never by a whole pixel per pixel.
    var bytesPerPixel: Int { bytesPerRow / width }

    /// The pixels inside the rectangle, or nil if it reaches past the edges.
    func cut(to rect: PixelRect) -> GainMapPixels? {
        guard rect.width > 0, rect.height > 0, rect.x >= 0, rect.y >= 0,
            rect.x + rect.width <= width, rect.y + rect.height <= height
        else { return nil }
        let rowLength = rect.width * bytesPerPixel
        var cut = Data(capacity: rowLength * rect.height)
        for row in rect.y..<(rect.y + rect.height) {
            let start = row * bytesPerRow + rect.x * bytesPerPixel
            cut.append(bytes.subdata(in: start..<(start + rowLength)))
        }
        return GainMapPixels(
            bytes: cut, width: rect.width, height: rect.height, bytesPerRow: rowLength)
    }

    /// The same picture at another size. Each new pixel copies its nearest old pixel, which
    /// works for every kind of gain map, and the gain map's soft brightness hides the steps.
    func resized(width newWidth: Int, height newHeight: Int) -> GainMapPixels {
        let channels = bytesPerPixel
        var result = Data(capacity: newWidth * newHeight * channels)
        for row in 0..<newHeight {
            let oldRow = min(row * height / newHeight, height - 1)
            for column in 0..<newWidth {
                let oldColumn = min(column * width / newWidth, width - 1)
                let start = oldRow * bytesPerRow + oldColumn * channels
                result.append(bytes.subdata(in: start..<(start + channels)))
            }
        }
        return GainMapPixels(
            bytes: result, width: newWidth, height: newHeight, bytesPerRow: newWidth * channels)
    }
}
