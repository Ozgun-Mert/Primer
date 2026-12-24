import Foundation

/// Something the user circled or brushed over with a finger, which disappears from the photo.
public struct RemovedArea: Codable, Hashable, Sendable {
    /// The finger's line covers this share of the photo's longer side on each side, so a thin
    /// thing can be brushed over and a circle has some room. Start value.
    public static let brushShare = 0.015

    /// Anything larger than this share of the photo can't be removed cleanly.
    public static let largestShare = 0.05

    /// Where the finger went, on the upright photo.
    public var path: [Position]

    /// Creates a removal from the finger's path.
    public init(path: [Position]) {
        self.path = path
    }

    /// The gap on an upright photo of the given size, in its pixels.
    public func gap(on photo: PixelSize) -> GapShape {
        let side = Double(max(photo.width, photo.height))
        return GapShape(
            points: path.map { $0.pixels(on: photo) }, radius: Self.brushShare * side)
    }

    /// The share of the photo the gap covers, counted on a grid.
    public func share(of photo: PixelSize) -> Double {
        let shape = gap(on: photo)
        let steps = 100
        var covered = 0
        for row in 0..<steps {
            for column in 0..<steps {
                let x = (Double(column) + 0.5) / Double(steps) * Double(photo.width)
                let y = (Double(row) + 0.5) / Double(steps) * Double(photo.height)
                if shape.contains(PixelPoint(x: x, y: y)) { covered += 1 }
            }
        }
        return Double(covered) / Double(steps * steps)
    }

    /// True when the area is small enough to remove cleanly.
    public func isRemovable(on photo: PixelSize) -> Bool {
        path.count > 0 && share(of: photo) <= Self.largestShare
    }
}

/// The pixels a removal covers: everything near the finger's line, and everything inside it
/// when the finger came back near where it started.
public struct GapShape: Equatable, Sendable {
    /// The finger's line, in pixels.
    public var points: [PixelPoint]

    /// How far the gap reaches from the line, in pixels.
    public var radius: Double

    /// Creates a gap from the finger's line and how far it reaches from it.
    public init(points: [PixelPoint], radius: Double) {
        self.points = points
        self.radius = radius
    }

    /// The line counts as a circle when its ends are closer than this many radii.
    static let closingRadii = 4.0

    /// True when the finger drew around something rather than over it.
    public var isClosed: Bool {
        guard points.count >= 3, let first = points.first, let last = points.last else {
            return false
        }
        return first.distance(to: last) <= radius * Self.closingRadii
    }

    /// True when the pixel at this point belongs to the gap.
    public func contains(_ point: PixelPoint) -> Bool {
        if isClosed && isInside(point) { return true }
        guard let first = points.first else { return false }
        if points.count == 1 { return point.distance(to: first) <= radius }
        for index in 1..<points.count
        where distance(from: point, toLineFrom: points[index - 1], to: points[index]) <= radius {
            return true
        }
        return false
    }

    /// The smallest rectangle of whole pixels that holds the gap.
    public var bounds: PixelRect {
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        let left = Int(((xs.min() ?? 0) - radius).rounded(.down))
        let top = Int(((ys.min() ?? 0) - radius).rounded(.down))
        let right = Int(((xs.max() ?? 0) + radius).rounded(.up))
        let bottom = Int(((ys.max() ?? 0) + radius).rounded(.up))
        return PixelRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// For every pixel of the rectangle, row by row, whether its middle lies in the gap.
    public func mask(in rect: PixelRect) -> [Bool] {
        var mask = [Bool](repeating: false, count: rect.width * rect.height)
        for row in 0..<rect.height {
            for column in 0..<rect.width {
                let point = PixelPoint(
                    x: Double(rect.x + column) + 0.5, y: Double(rect.y + row) + 0.5)
                mask[row * rect.width + column] = contains(point)
            }
        }
        return mask
    }

    /// Whether the point lies inside the closed line, by counting how often a line to the
    /// right crosses it.
    private func isInside(_ point: PixelPoint) -> Bool {
        var inside = false
        var previous = points[points.count - 1]
        for current in points {
            if (current.y > point.y) != (previous.y > point.y) {
                let crossing =
                    (previous.x - current.x) * (point.y - current.y) / (previous.y - current.y)
                    + current.x
                if point.x < crossing { inside.toggle() }
            }
            previous = current
        }
        return inside
    }

    private func distance(from point: PixelPoint, toLineFrom start: PixelPoint, to end: PixelPoint)
        -> Double
    {
        let (dx, dy) = (end.x - start.x, end.y - start.y)
        let length = dx * dx + dy * dy
        guard length > 0 else { return point.distance(to: start) }
        let along = min(max(((point.x - start.x) * dx + (point.y - start.y) * dy) / length, 0), 1)
        return point.distance(to: PixelPoint(x: start.x + along * dx, y: start.y + along * dy))
    }
}
