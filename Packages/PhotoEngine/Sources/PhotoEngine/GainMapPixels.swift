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
        let letters = (0..<4).map { index in
            Character(UnicodeScalar(UInt8((format >> (24 - index * 8)) & 0xFF)))
        }
        switch String(letters) {
        case "L008": return 1
        case "L016", "L00h", "2C08": return 2
        case "24RG": return 3
        case "L00f", "BGRA", "RGBA", "2C0h": return 4
        case "RGhA": return 8
        default: return nil
        }
    }

    /// The pixels inside the rectangle, or nil if it reaches past the edges.
    func cut(to rect: PixelRect) -> GainMapPixels? {
        guard rect.width > 0, rect.height > 0, rect.x >= 0, rect.y >= 0,
            rect.x + rect.width <= width, rect.y + rect.height <= height
        else { return nil }
        let used = rect.width * bytesPerPixel
        let rowLength = Self.rowLength(width: rect.width, bytesPerPixel: bytesPerPixel)
        var cut = Data(capacity: rowLength * rect.height)
        for row in rect.y..<(rect.y + rect.height) {
            let start = row * bytesPerRow + rect.x * bytesPerPixel
            cut.append(bytes.subdata(in: start..<(start + used)))
            cut.append(Data(count: rowLength - used))
        }
        return GainMapPixels(
            bytes: cut, width: rect.width, height: rect.height, bytesPerRow: rowLength,
            bytesPerPixel: bytesPerPixel)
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
