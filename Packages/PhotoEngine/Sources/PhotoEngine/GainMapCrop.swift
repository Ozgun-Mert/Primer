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

    /// The same picture at another size, each new pixel blended from its four nearest pixels.
    func resized(width newWidth: Int, height newHeight: Int) -> GainMapPixels {
        let channels = bytesPerPixel
        let source = [UInt8](bytes)
        var result = [UInt8](repeating: 0, count: newWidth * newHeight * channels)
        for row in 0..<newHeight {
            let y = position(of: row, among: newHeight, over: height)
            for column in 0..<newWidth {
                let x = position(of: column, among: newWidth, over: width)
                for channel in 0..<channels {
                    let index = (row * newWidth + column) * channels + channel
                    result[index] = blend(x: x, y: y, channel: channel, from: source)
                }
            }
        }
        return GainMapPixels(
            bytes: Data(result), width: newWidth, height: newHeight,
            bytesPerRow: newWidth * channels)
    }

    /// Where the middle of a new pixel lands among the old ones.
    private func position(of new: Int, among newCount: Int, over oldCount: Int) -> Double {
        let middle = (Double(new) + 0.5) * Double(oldCount) / Double(newCount) - 0.5
        return min(max(middle, 0), Double(oldCount - 1))
    }

    private func blend(x: Double, y: Double, channel: Int, from source: [UInt8]) -> UInt8 {
        let left = Int(x)
        let top = Int(y)
        let right = min(left + 1, width - 1)
        let bottom = min(top + 1, height - 1)
        let across = x - Double(left)
        let down = y - Double(top)
        let value = { (column: Int, row: Int) in
            Double(source[row * bytesPerRow + column * bytesPerPixel + channel])
        }
        let upper = value(left, top) * (1 - across) + value(right, top) * across
        let lower = value(left, bottom) * (1 - across) + value(right, bottom) * across
        return UInt8((upper * (1 - down) + lower * down).rounded())
    }
}
