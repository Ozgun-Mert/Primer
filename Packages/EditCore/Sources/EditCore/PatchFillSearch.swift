import Foundation

/// Finding and copying the best piece for one place in the gap.
extension FillState {
    /// The middle of the whole piece outside the gap that looks most like the known pixels
    /// around `target`.
    func bestSource(for target: Int) -> Int {
        let (column, row) = (target % width, target / width)
        // The known pixels of the target's piece, as moves from its middle.
        var known: [KnownPixel] = []
        for y in max(row - radius, 0)...min(row + radius, height - 1) {
            for x in max(column - radius, 0)...min(column + radius, width - 1)
            where !missing[y * width + x] {
                known.append(KnownPixel(x: x - column, y: y - row, pixel: y * width + x))
            }
        }
        var best = sourceMiddles.first ?? target
        var bestDistance = Double.infinity
        for middle in sourceMiddles {
            let distance = difference(known, middle: middle, giveUpAbove: bestDistance)
            if distance < bestDistance {
                bestDistance = distance
                best = middle
            }
        }
        return best
    }

    /// The summed squared colour differences between the known pixels and the same places
    /// around `middle`, stopping early once it can't beat the best so far.
    private func difference(
        _ known: [KnownPixel], middle: Int, giveUpAbove limit: Double
    ) -> Double {
        let (column, row) = (middle % width, middle / width)
        var total = 0.0
        for place in known {
            let source = (row + place.y) * width + column + place.x
            for channel in 0..<3 {
                let change = Double(
                    pixels.pixels[place.pixel * 4 + channel] - pixels.pixels[source * 4 + channel])
                total += change * change
            }
            if total >= limit { return total }
        }
        return total
    }

    /// Copies the missing pixels of the target's piece from the same places around the source.
    mutating func copy(from source: Int, to target: Int) {
        let trusted = trust(around: target)
        let move = PixelOffset(
            x: source % width - target % width, y: source / width - target / width)
        var filled: [Int] = []
        forEachPixel(around: target) { pixel in
            if missing[pixel] { filled.append(pixel) }
        }
        for pixel in filled {
            let from = pixel + move.y * width + move.x
            for channel in 0..<4 {
                pixels.pixels[pixel * 4 + channel] = pixels.pixels[from * 4 + channel]
            }
            missing[pixel] = false
            sureness[pixel] = trusted
            sources[pixel] = move
        }
    }
}

/// A known pixel of the piece being filled: where it lies from the piece's middle, and which
/// pixel of the picture it is.
struct KnownPixel {
    let x: Int
    let y: Int
    let pixel: Int
}
