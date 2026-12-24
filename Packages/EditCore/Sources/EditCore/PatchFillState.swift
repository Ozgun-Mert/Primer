import Foundation

/// The changing state of one patch fill: what is still missing, how sure each pixel is, and
/// where each filled pixel came from.
struct FillState {
    let width: Int
    let height: Int
    let radius = PatchFill.pieceRadius

    /// The picture as it gets filled.
    var pixels: MakeupPatch

    /// Still missing, row by row.
    var missing: [Bool]

    /// How much each pixel can be trusted: 1 for the photo's own pixels, less for filled ones.
    var sureness: [Double]

    /// For every pixel, where it was copied from.
    var sources: [PixelOffset]

    /// The middles of the pieces that may be copied: pieces wholly outside the gap.
    let sourceMiddles: [Int]

    /// The brightness of the photo's own pixels, for the direction of lines.
    let brightness: [Double]

    init(fill: PatchFill) {
        width = fill.picture.area.width
        height = fill.picture.area.height
        pixels = fill.picture
        missing = fill.gap
        sureness = fill.gap.map { $0 ? 0 : 1 }
        sources = Array(repeating: .none, count: fill.gap.count)
        brightness = (0..<fill.gap.count).map { index in
            let colour = fill.picture.colour(at: index)
            return (colour.red + colour.green + colour.blue) / 3
        }
        sourceMiddles = Self.wholePieces(
            width: width, height: height, gap: fill.gap, radius: radius)
    }

    /// The middles of all pieces that lie inside the picture and outside the gap.
    private static func wholePieces(width: Int, height: Int, gap: [Bool], radius: Int) -> [Int] {
        // A running count of gap pixels in each square, from the sums of the rows above.
        var sums = [Int](repeating: 0, count: (width + 1) * (height + 1))
        for row in 0..<height {
            for column in 0..<width {
                let here = gap[row * width + column] ? 1 : 0
                sums[(row + 1) * (width + 1) + column + 1] =
                    here + sums[row * (width + 1) + column + 1]
                    + sums[(row + 1) * (width + 1) + column] - sums[row * (width + 1) + column]
            }
        }
        var middles: [Int] = []
        guard width > 2 * radius, height > 2 * radius else { return middles }
        for row in radius..<(height - radius) {
            for column in radius..<(width - radius) {
                let (top, bottom) = (row - radius, row + radius + 1)
                let (left, right) = (column - radius, column + radius + 1)
                let count =
                    sums[bottom * (width + 1) + right] - sums[top * (width + 1) + right]
                    - sums[bottom * (width + 1) + left] + sums[top * (width + 1) + left]
                if count == 0 { middles.append(row * width + column) }
            }
        }
        return middles
    }

    /// The missing pixel next to known ones whose piece should be filled next: the one with
    /// the most trusted neighbours and the strongest line running into the gap.
    func mostUrgentEdgePixel() -> Int? {
        var best: Int?
        var bestPriority = -1.0
        for index in missing.indices where missing[index] && isOnEdge(index) {
            let priority = trust(around: index) * dataTerm(at: index)
            if priority > bestPriority {
                bestPriority = priority
                best = index
            }
        }
        return best
    }

    private func isOnEdge(_ index: Int) -> Bool {
        let (column, row) = (index % width, index / width)
        let neighbours = [
            (column - 1, row), (column + 1, row), (column, row - 1), (column, row + 1),
        ]
        return neighbours.contains { x, y in
            x >= 0 && y >= 0 && x < width && y < height && !missing[y * width + x]
        }
    }

    /// The average sureness of the piece around a pixel.
    func trust(around index: Int) -> Double {
        var total = 0.0
        var count = 0
        forEachPixel(around: index) { pixel in
            total += sureness[pixel]
            count += 1
        }
        return count > 0 ? total / Double(count) : 0
    }

    /// How strongly a line of the photo runs into the gap at this pixel: the brightness change
    /// along the gap's edge times how straight it meets the edge.
    private func dataTerm(at index: Int) -> Double {
        let (column, row) = (index % width, index / width)
        let line = strongestLine(near: column, row)
        let edge = edgeDirection(at: column, row)
        // The line runs across the brightness change, so turn the change by a quarter turn.
        let along = abs(-line.y * edge.x + line.x * edge.y)
        return max(along, PatchFill.smallestDataTerm)
    }

    /// The largest brightness change among the known pixels next to the given one.
    private func strongestLine(near column: Int, _ row: Int) -> (x: Double, y: Double) {
        var strongest = (x: 0.0, y: 0.0)
        for y in max(row - 1, 1)...min(row + 1, height - 2) {
            for x in max(column - 1, 1)...min(column + 1, width - 2) {
                let (left, right) = (y * width + x - 1, y * width + x + 1)
                let (above, below) = ((y - 1) * width + x, (y + 1) * width + x)
                guard [left, right, above, below].allSatisfy({ !missing[$0] }) else { continue }
                let change = (
                    x: (brightness[right] - brightness[left]) / 2,
                    y: (brightness[below] - brightness[above]) / 2
                )
                if hypot(change.x, change.y) > hypot(strongest.x, strongest.y) {
                    strongest = change
                }
            }
        }
        return strongest
    }

    /// The direction from the gap towards the known pixels, of length 1.
    private func edgeDirection(at column: Int, _ row: Int) -> (x: Double, y: Double) {
        var direction = (x: 0.0, y: 0.0)
        for y in max(row - 1, 0)...min(row + 1, height - 1) {
            for x in max(column - 1, 0)...min(column + 1, width - 1)
            where !missing[y * width + x] {
                direction.x += Double(x - column)
                direction.y += Double(y - row)
            }
        }
        let length = hypot(direction.x, direction.y)
        return length > 0 ? (direction.x / length, direction.y / length) : (0, 0)
    }

    /// Calls `body` with every pixel of the piece around `index` that lies inside the picture.
    func forEachPixel(around index: Int, _ body: (Int) -> Void) {
        let (column, row) = (index % width, index / width)
        for y in max(row - radius, 0)...min(row + radius, height - 1) {
            for x in max(column - radius, 0)...min(column + radius, width - 1) {
                body(y * width + x)
            }
        }
    }
}
