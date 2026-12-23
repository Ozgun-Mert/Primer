/// A point on a photo in pixels from its top left corner, between pixel centres where needed.
public struct PixelPoint: Codable, Equatable, Sendable {
    public var x: Double

    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    /// The point a share of the way to another one: 0 is this point, 1 is the other.
    public func moved(towards other: PixelPoint, by share: Double) -> PixelPoint {
        PixelPoint(x: x + (other.x - x) * share, y: y + (other.y - y) * share)
    }

    /// How far another point is, in pixels.
    public func distance(to other: PixelPoint) -> Double {
        let (dx, dy) = (other.x - x, other.y - y)
        return (dx * dx + dy * dy).squareRoot()
    }
}

extension Position {
    /// The same point in pixels on a photo of the given size.
    public func pixels(on photo: PixelSize) -> PixelPoint {
        PixelPoint(x: x * Double(photo.width), y: y * Double(photo.height))
    }
}

extension Array where Element == PixelPoint {
    /// The point in the middle of all the points.
    var middle: PixelPoint {
        guard !isEmpty else { return PixelPoint(x: 0, y: 0) }
        let x = reduce(0) { $0 + $1.x } / Double(count)
        let y = reduce(0) { $0 + $1.y } / Double(count)
        return PixelPoint(x: x, y: y)
    }

    /// The width from the leftmost to the rightmost point.
    var width: Double {
        guard let left = map(\.x).min(), let right = map(\.x).max() else { return 0 }
        return right - left
    }

    /// A smooth closed curve through the points, with `steps` points between two of them.
    ///
    /// The curve is a Catmull-Rom spline, which passes through every point and has no corners.
    func smoothClosedCurve(steps: Int = 4) -> [PixelPoint] {
        guard count >= 3 else { return self }
        var curve: [PixelPoint] = []
        for index in indices {
            let before = self[(index + count - 1) % count]
            let start = self[index]
            let end = self[(index + 1) % count]
            let after = self[(index + 2) % count]
            for step in 0..<steps {
                let share = Double(step) / Double(steps)
                curve.append(catmullRom(before, start, end, after, share))
            }
        }
        return curve
    }
}

/// The point at `share` between `start` and `end` on a Catmull-Rom curve.
private func catmullRom(
    _ before: PixelPoint, _ start: PixelPoint, _ end: PixelPoint, _ after: PixelPoint,
    _ share: Double
) -> PixelPoint {
    func blend(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
        let t = share
        return 0.5
            * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                + (3 * b - a - 3 * c + d) * t * t * t)
    }
    return PixelPoint(
        x: blend(before.x, start.x, end.x, after.x), y: blend(before.y, start.y, end.y, after.y))
}
