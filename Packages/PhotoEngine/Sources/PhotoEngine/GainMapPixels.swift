import EditCore
import Foundation

/// The pixels of a gain map, row after row. Rows may be padded at their end.
struct GainMapPixels {
    var bytes: Data
    var width: Int
    var height: Int
    var bytesPerRow: Int
    var bytesPerPixel: Int

    /// Rows start at a multiple of this many bytes, as in Apple's own gain maps.
    static let rowAlignment = 16

    init(bytes: Data, width: Int, height: Int, bytesPerRow: Int, bytesPerPixel: Int) {
        self.bytes = bytes
        self.width = width
        self.height = height
        self.bytesPerRow = bytesPerRow
        self.bytesPerPixel = bytesPerPixel
    }

    /// Reads a gain map from its bytes and the layout Image I/O describes it with. Returns nil
    /// for a layout that doesn't match the bytes or a pixel format Primer doesn't know.
    init?(bytes: Data, layout: [String: Any]) {
        guard let width = layout["Width"] as? Int,
            let height = layout["Height"] as? Int,
            let bytesPerRow = layout["BytesPerRow"] as? Int,
            let format = layout["PixelFormat"] as? UInt32,
            let bytesPerPixel = Self.bytesPerPixel(of: format),
            width > 0, height > 0, bytesPerRow >= width * bytesPerPixel,
            bytes.count >= bytesPerRow * height
        else { return nil }
        self.init(
            bytes: bytes, width: width, height: height, bytesPerRow: bytesPerRow,
            bytesPerPixel: bytesPerPixel)
    }

    /// The bytes for one pixel of a Core Video pixel format, or nil for one Primer can't cut.
    static func bytesPerPixel(of format: UInt32) -> Int? {
        // The formats are four letters, such as L008 for one 8-bit channel.
        switch String(fourLetters: format) {
        case "L008": return 1
        case "L016", "L00h", "2C08": return 2
        case "24RG": return 3
        case "L00f", "BGRA", "RGBA", "2C0h": return 4
        case "RGhA": return 8
        default: return nil
        }
    }

    /// The pixels inside the rectangle. Where it reaches past an edge, as with Fill
    /// background, the gain map is mirrored at that edge, like the photo. Nil for a rectangle
    /// that reaches further than the gain map's own size past an edge.
    func cut(to rect: PixelRect) -> GainMapPixels? {
        guard rect.width > 0, rect.height > 0, rect.x >= -width, rect.y >= -height,
            rect.x + rect.width <= 2 * width, rect.y + rect.height <= 2 * height
        else { return nil }
        let rowLength = Self.rowLength(width: rect.width, bytesPerPixel: bytesPerPixel)
        var cut = Data(capacity: rowLength * rect.height)
        let inside = rect.x >= 0 && rect.x + rect.width <= width
        for row in rect.y..<(rect.y + rect.height) {
            let rowStart = Self.mirrored(row, within: height) * bytesPerRow
            if inside {
                let start = rowStart + rect.x * bytesPerPixel
                cut.append(bytes.subdata(in: start..<(start + rect.width * bytesPerPixel)))
            } else {
                for column in rect.x..<(rect.x + rect.width) {
                    let start = rowStart + Self.mirrored(column, within: width) * bytesPerPixel
                    cut.append(bytes.subdata(in: start..<(start + bytesPerPixel)))
                }
            }
            cut.append(Data(count: rowLength - rect.width * bytesPerPixel))
        }
        return GainMapPixels(
            bytes: cut, width: rect.width, height: rect.height, bytesPerRow: rowLength,
            bytesPerPixel: bytesPerPixel)
    }

    /// A row or column number mirrored at the edges of `count` rows or columns.
    private static func mirrored(_ index: Int, within count: Int) -> Int {
        if index < 0 { return min(-index - 1, count - 1) }
        if index >= count { return max(2 * count - index - 1, 0) }
        return index
    }

    /// The same picture at another size. Each new pixel copies its nearest old pixel, which
    /// works for every kind of gain map, and the gain map's soft brightness hides the steps.
    func resized(width newWidth: Int, height newHeight: Int) -> GainMapPixels {
        let rowLength = Self.rowLength(width: newWidth, bytesPerPixel: bytesPerPixel)
        var result = Data(capacity: rowLength * newHeight)
        for row in 0..<newHeight {
            let oldRow = min(row * height / newHeight, height - 1)
            for column in 0..<newWidth {
                let oldColumn = min(column * width / newWidth, width - 1)
                let start = oldRow * bytesPerRow + oldColumn * bytesPerPixel
                result.append(bytes.subdata(in: start..<(start + bytesPerPixel)))
            }
            result.append(Data(count: rowLength - newWidth * bytesPerPixel))
        }
        return GainMapPixels(
            bytes: result, width: newWidth, height: newHeight, bytesPerRow: rowLength,
            bytesPerPixel: bytesPerPixel)
    }

    /// The same picture turned around its middle and enlarged like the photo, in the same
    /// frame. Each pixel copies the nearest pixel it came from.
    func turned(by turn: Double) -> GainMapPixels {
        guard turn != 0 else { return self }
        let enlargement = Straightening.enlargement(
            for: turn, width: Double(width), height: Double(height))
        let rowLength = Self.rowLength(width: width, bytesPerPixel: bytesPerPixel)
        var result = Data(capacity: rowLength * height)
        let middleX = Double(width) / 2
        let middleY = Double(height) / 2
        let (cosine, sine) = (cos(turn), sin(turn))
        for row in 0..<height {
            // Upwards is positive in the turn's maths, and rows count downwards.
            let up = middleY - (Double(row) + 0.5)
            for column in 0..<width {
                let across = Double(column) + 0.5 - middleX
                let fromX = (cosine * across + sine * up) / enlargement
                let fromUp = (-sine * across + cosine * up) / enlargement
                let oldColumn = min(max(Int(middleX + fromX), 0), width - 1)
                let oldRow = min(max(Int(middleY - fromUp), 0), height - 1)
                let start = oldRow * bytesPerRow + oldColumn * bytesPerPixel
                result.append(bytes.subdata(in: start..<(start + bytesPerPixel)))
            }
            result.append(Data(count: rowLength - width * bytesPerPixel))
        }
        return GainMapPixels(
            bytes: result, width: width, height: height, bytesPerRow: rowLength,
            bytesPerPixel: bytesPerPixel)
    }

    /// The length of a row of `width` pixels, padded like Apple's gain maps.
    private static func rowLength(width: Int, bytesPerPixel: Int) -> Int {
        let used = width * bytesPerPixel
        return (used + rowAlignment - 1) / rowAlignment * rowAlignment
    }
}
