/// The shape of one area of makeup on a photo, in pixels, with a soft edge.
///
/// Makeup is full strength deeper inside the outline than `softEdge`, and fades to nothing at the
/// outline. Holes, such as the opening of the mouth, get no makeup and fade the same way.
public struct MakeupOutline: Equatable, Sendable {
    /// The outer edge, as a closed line of points.
    public var edge: [PixelPoint]

    /// Areas inside the edge that stay clean, each a closed line of points.
    public var holes: [[PixelPoint]]

    /// How wide the fade is, in pixels.
    public var softEdge: Double

    /// Creates an outline from its edge, its holes and its fade.
    public init(edge: [PixelPoint], holes: [[PixelPoint]] = [], softEdge: Double) {
        self.edge = edge
        self.holes = holes
        self.softEdge = max(softEdge, 0.5)
    }

    /// The pixels the outline can touch, clipped to the photo.
    public func pixelBounds(on photo: PixelSize) -> PixelRect? {
        guard let left = edge.map(\.x).min(), let right = edge.map(\.x).max(),
            let top = edge.map(\.y).min(), let bottom = edge.map(\.y).max()
        else { return nil }
        let minX = max(Int(left.rounded(.down)), 0)
        let minY = max(Int(top.rounded(.down)), 0)
        let maxX = min(Int(right.rounded(.up)), photo.width)
        let maxY = min(Int(bottom.rounded(.up)), photo.height)
        guard maxX > minX, maxY > minY else { return nil }
        return PixelRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// How much makeup the pixel whose top left corner is at `x`, `y` gets, from 0 to 1.
    public func coverage(x: Int, y: Int) -> Double {
        let centre = PixelPoint(x: Double(x) + 0.5, y: Double(y) + 0.5)
        guard Self.contains(centre, in: edge) else { return 0 }
        var share = fade(Self.distance(from: centre, to: edge))
        for hole in holes where share > 0 {
            if Self.contains(centre, in: hole) { return 0 }
            share *= fade(Self.distance(from: centre, to: hole))
        }
        return share
    }

    /// A smooth fade from 0 at the edge to 1 at `softEdge` inside it.
    private func fade(_ distance: Double) -> Double {
        let share = min(distance / softEdge, 1)
        return share * share * (3 - 2 * share)
    }

    /// Whether the point lies inside the closed line, counting crossings of a line to the right.
    static func contains(_ point: PixelPoint, in shape: [PixelPoint]) -> Bool {
        var inside = false
        var previous = shape.last ?? point
        for current in shape {
            let crosses = (current.y > point.y) != (previous.y > point.y)
            if crosses {
                let crossingX =
                    current.x + (point.y - current.y) / (previous.y - current.y)
                    * (previous.x - current.x)
                if point.x < crossingX { inside.toggle() }
            }
            previous = current
        }
        return inside
    }

    /// The distance from the point to the nearest side of the closed line.
    static func distance(from point: PixelPoint, to shape: [PixelPoint]) -> Double {
        var nearest = Double.infinity
        var previous = shape.last ?? point
        for current in shape {
            nearest = min(nearest, distance(from: point, toSideFrom: previous, to: current))
            previous = current
        }
        return nearest
    }

    private static func distance(
        from point: PixelPoint, toSideFrom start: PixelPoint, to end: PixelPoint
    ) -> Double {
        let (sideX, sideY) = (end.x - start.x, end.y - start.y)
        let length = sideX * sideX + sideY * sideY
        guard length > 0 else { return point.distance(to: start) }
        let along = ((point.x - start.x) * sideX + (point.y - start.y) * sideY) / length
        return point.distance(to: start.moved(towards: end, by: min(max(along, 0), 1)))
    }
}
