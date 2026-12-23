import Foundation

/// Removes a spot by copying clean skin from right next to it and blending the edge, from
/// docs/ARCHITECTURE.md, section 8.
public enum SpotRemover {
    /// The copy reaches this far past the spot's radius, where it fades into the skin around.
    public static let blendShare = 1.3

    /// Clean skin is looked for this many radii away from the spot's middle.
    static let searchDistance = 2.4

    /// The ring around a spot whose colour the copy is matched to, in radii.
    static let ring = 1.3...1.7

    /// How far from a spot's middle the copy, its source and their rings can reach, in radii.
    public static let reach = searchDistance + ring.upperBound + 1

    /// The patch with the spot covered, and how much each pixel changed, from 0 to 1. Pixels
    /// further than `blendShare` radii from the middle keep their exact values.
    public static func removing(
        spotAt centre: PixelPoint, radius: Double, from patch: MakeupPatch
    ) -> (patch: MakeupPatch, weights: [Double])? {
        let target = SpotPatch(patch: patch, radius: max(radius, 1))
        guard let source = target.bestSource(for: centre) else { return nil }
        return target.copying(from: source, to: centre)
    }
}

/// A patch seen as a grid of colours around one spot.
struct SpotPatch {
    let patch: MakeupPatch
    let radius: Double

    /// The clean place next to the spot whose ring matches the spot's ring best and whose
    /// middle is most even, so that no other spot or feature is copied.
    func bestSource(for centre: PixelPoint) -> PixelPoint? {
        guard let targetRing = mean(around: centre, in: SpotRemover.ring) else { return nil }
        let candidates = (0..<8).map { step -> PixelPoint in
            let angle = Double(step) / 8 * 2 * Double.pi
            let distance = SpotRemover.searchDistance * radius
            return PixelPoint(
                x: centre.x + distance * cos(angle), y: centre.y + distance * sin(angle))
        }
        let scored = candidates.compactMap { source -> (point: PixelPoint, score: Double)? in
            guard let ring = mean(around: source, in: SpotRemover.ring),
                let spread = spread(around: source)
            else { return nil }
            return (source, ring.squaredDistance(to: targetRing) + spread)
        }
        return scored.min { $0.score < $1.score }?.point
    }

    /// The spot covered by the source's pixels, shifted to the colour around the spot.
    func copying(
        from source: PixelPoint, to centre: PixelPoint
    ) -> (patch: MakeupPatch, weights: [Double])? {
        guard let targetRing = mean(around: centre, in: SpotRemover.ring),
            let sourceRing = mean(around: source, in: SpotRemover.ring)
        else { return nil }
        var painted = patch
        var weights = [Double](repeating: 0, count: patch.area.width * patch.area.height)
        let reach = radius * SpotRemover.blendShare
        for (x, y) in pixels(within: reach, of: centre) {
            let distance = PixelPoint(x: Double(x) + 0.5, y: Double(y) + 0.5).distance(to: centre)
            let fade = min(max((reach - distance) / (reach - radius), 0), 1)
            let weight = fade * fade * (3 - 2 * fade)
            let from = (
                Int((Double(x) + source.x - centre.x).rounded()),
                Int((Double(y) + source.y - centre.y).rounded())
            )
            guard weight > 0, let index = index(x, y), let copied = colour(from.0, from.1)
            else { continue }
            let old = patch.colour(at: index)
            let new = copied.adding(targetRing).subtracting(sourceRing)
            painted.pixels[index * 4] = Float(old.red + (new.red - old.red) * weight)
            painted.pixels[index * 4 + 1] = Float(old.green + (new.green - old.green) * weight)
            painted.pixels[index * 4 + 2] = Float(old.blue + (new.blue - old.blue) * weight)
            weights[index] = weight
        }
        return (painted, weights)
    }

    /// The usual colour of the pixels between two distances from a point, in radii, or nil if
    /// the ring leaves the patch. It is the median of each channel, so a bit of an eye or a hair
    /// in the ring doesn't shift it.
    private func mean(around centre: PixelPoint, in ring: ClosedRange<Double>) -> RGBColour? {
        var colours: [RGBColour] = []
        for (x, y) in pixels(within: ring.upperBound * radius, of: centre) {
            guard let colour = colour(x, y) else { return nil }
            let distance = PixelPoint(x: Double(x) + 0.5, y: Double(y) + 0.5).distance(to: centre)
            if distance >= ring.lowerBound * radius { colours.append(colour) }
        }
        guard !colours.isEmpty else { return nil }
        func median(_ values: [Double]) -> Double { values.sorted()[values.count / 2] }
        return RGBColour(
            red: median(colours.map(\.red)), green: median(colours.map(\.green)),
            blue: median(colours.map(\.blue)))
    }

    /// How much the pixels inside the radius differ from their ring, so a source with a spot,
    /// a hair or an eye in it scores badly.
    private func spread(around centre: PixelPoint) -> Double? {
        guard let ring = mean(around: centre, in: SpotRemover.ring) else { return nil }
        var total = 0.0
        var count = 0.0
        for (x, y) in pixels(within: radius * SpotRemover.blendShare, of: centre) {
            guard let colour = colour(x, y) else { return nil }
            total += colour.squaredDistance(to: ring)
            count += 1
        }
        return count > 0 ? total / count : nil
    }

    /// The photo pixels whose centres lie within a distance of a point.
    private func pixels(within distance: Double, of centre: PixelPoint) -> [(Int, Int)] {
        let left = Int((centre.x - distance).rounded(.down))
        let top = Int((centre.y - distance).rounded(.down))
        let right = Int((centre.x + distance).rounded(.up))
        let bottom = Int((centre.y + distance).rounded(.up))
        guard right >= left, bottom >= top else { return [] }
        var found: [(Int, Int)] = []
        for y in top...bottom {
            for x in left...right
            where PixelPoint(x: Double(x) + 0.5, y: Double(y) + 0.5).distance(to: centre)
                <= distance
            {
                found.append((x, y))
            }
        }
        return found
    }

    private func index(_ x: Int, _ y: Int) -> Int? {
        let column = x - patch.area.x
        let row = y - patch.area.y
        guard column >= 0, row >= 0, column < patch.area.width, row < patch.area.height else {
            return nil
        }
        return row * patch.area.width + column
    }

    private func colour(_ x: Int, _ y: Int) -> RGBColour? {
        index(x, y).map { patch.colour(at: $0) }
    }
}

extension RGBColour {
    func adding(_ other: RGBColour) -> RGBColour {
        RGBColour(red: red + other.red, green: green + other.green, blue: blue + other.blue)
    }

    func subtracting(_ other: RGBColour) -> RGBColour {
        RGBColour(red: red - other.red, green: green - other.green, blue: blue - other.blue)
    }

    func squaredDistance(to other: RGBColour) -> Double {
        let difference = subtracting(other)
        return difference.red * difference.red + difference.green * difference.green
            + difference.blue * difference.blue
    }
}
