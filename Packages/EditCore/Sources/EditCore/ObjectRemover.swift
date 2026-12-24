/// Removes something from a piece of the photo: finds what should be there on a small copy,
/// which is fast, then copies the pieces at full size and blends their seams.
public enum ObjectRemover {
    /// The search runs on a copy whose longer side is at most this many pixels.
    public static let searchSide = 160.0

    /// The piece of the photo with the gap filled, and 1 for every changed pixel, 0 elsewhere.
    /// `gap` is true for every pixel of the piece that disappears, row by row.
    public static func removing(gap: [Bool], from patch: MakeupPatch) -> (
        patch: MakeupPatch, weights: [Double]
    ) {
        let (width, height) = (patch.area.width, patch.area.height)
        let scale = min(1, searchSide / Double(max(width, height)))
        let small = Shrunk(patch: patch, gap: gap, scale: scale)
        let (filled, sources) = PatchFill(picture: small.patch, gap: small.gap).filled()
        let blend = SeamBlend(small: small, filled: filled, sources: sources, scale: scale)
        var result = patch
        for index in gap.indices where gap[index] {
            let colour = blend.colour(at: index % width, index / width, in: patch, gap: gap)
            result.pixels.replaceSubrange((index * 4)..<(index * 4 + 3), with: colour)
        }
        return (result, gap.map { $0 ? 1 : 0 })
    }
}

/// A smaller copy of a piece of the photo and its gap. A small pixel is in the gap when any
/// pixel it stands for is.
struct Shrunk {
    let patch: MakeupPatch
    let gap: [Bool]

    init(patch full: MakeupPatch, gap fullGap: [Bool], scale: Double) {
        let (fullWidth, fullHeight) = (full.area.width, full.area.height)
        let width = max(Int((Double(fullWidth) * scale).rounded(.up)), 1)
        let height = max(Int((Double(fullHeight) * scale).rounded(.up)), 1)
        var sums = [Float](repeating: 0, count: width * height * 4)
        var counts = [Float](repeating: 0, count: width * height)
        var gap = [Bool](repeating: false, count: width * height)
        for row in 0..<fullHeight {
            let smallRow = min(Int(Double(row) * scale), height - 1)
            for column in 0..<fullWidth {
                let small = smallRow * width + min(Int(Double(column) * scale), width - 1)
                let index = row * fullWidth + column
                if fullGap[index] { gap[small] = true }
                counts[small] += 1
                for channel in 0..<4 {
                    sums[small * 4 + channel] += full.pixels[index * 4 + channel]
                }
            }
        }
        let pixels = (0..<sums.count).map { sums[$0] / max(counts[$0 / 4], 1) }
        patch = MakeupPatch(
            area: PixelRect(x: 0, y: 0, width: width, height: height), pixels: pixels)
        self.gap = gap
    }
}

/// The colour of one full-size gap pixel: the average of the pixels that the sources of the
/// nearby small pixels point to, so neighbouring pieces fade into each other. Where none
/// points outside the gap, the small filled copy gives the colour.
struct SeamBlend {
    let small: Shrunk
    let filled: MakeupPatch
    let sources: [PixelOffset]
    let scale: Double

    /// Small pixels this far around count.
    static let reach = 1

    func colour(at column: Int, _ row: Int, in full: MakeupPatch, gap: [Bool]) -> [Float] {
        let (width, height) = (full.area.width, full.area.height)
        let smallWidth = small.patch.area.width
        let smallHeight = small.patch.area.height
        let smallColumn = min(Int(Double(column) * scale), smallWidth - 1)
        let smallRow = min(Int(Double(row) * scale), smallHeight - 1)
        var total: [Float] = [0, 0, 0]
        var count: Float = 0
        for y in max(smallRow - Self.reach, 0)...min(smallRow + Self.reach, smallHeight - 1) {
            for x in max(
                smallColumn - Self.reach, 0)...min(smallColumn + Self.reach, smallWidth - 1)
            where small.gap[y * smallWidth + x] {
                let move = sources[y * smallWidth + x]
                let fromX = column + Int((Double(move.x) / scale).rounded())
                let fromY = row + Int((Double(move.y) / scale).rounded())
                guard fromX >= 0, fromY >= 0, fromX < width, fromY < height,
                    !gap[fromY * width + fromX]
                else { continue }
                for channel in 0..<3 {
                    total[channel] += full.pixels[(fromY * width + fromX) * 4 + channel]
                }
                count += 1
            }
        }
        guard count > 0 else {
            let index = smallRow * smallWidth + smallColumn
            return Array(filled.pixels[(index * 4)..<(index * 4 + 3)])
        }
        return total.map { $0 / count }
    }
}
