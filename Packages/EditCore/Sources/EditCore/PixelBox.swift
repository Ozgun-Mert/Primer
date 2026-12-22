/// A rectangle in pixels with fractional edges, for the planner's arithmetic before it rounds.
struct PixelBox: Equatable {
    var minX: Double
    var minY: Double
    var maxX: Double
    var maxY: Double

    init(minX: Double, minY: Double, maxX: Double, maxY: Double) {
        self.minX = minX
        self.minY = minY
        self.maxX = maxX
        self.maxY = maxY
    }

    /// The area's rectangle on a photo of the given size.
    init(_ area: Area, on photo: PixelSize) {
        let width = Double(photo.width)
        let height = Double(photo.height)
        self.init(
            minX: area.x * width,
            minY: area.y * height,
            maxX: (area.x + area.width) * width,
            maxY: (area.y + area.height) * height
        )
    }

    var width: Double { maxX - minX }
    var height: Double { maxY - minY }
    var middleX: Double { (minX + maxX) / 2 }
    var middleY: Double { (minY + maxY) / 2 }

    /// The smallest box around all the given boxes, or nil when there are none.
    static func around(_ boxes: [PixelBox]) -> PixelBox? {
        guard let first = boxes.first else { return nil }
        return boxes.dropFirst().reduce(first) { joined, box in
            PixelBox(
                minX: min(joined.minX, box.minX),
                minY: min(joined.minY, box.minY),
                maxX: max(joined.maxX, box.maxX),
                maxY: max(joined.maxY, box.maxY)
            )
        }
    }

    /// The part of this box that lies on a photo of the given size.
    func kept(on photo: PixelSize) -> PixelBox {
        let right = Double(photo.width)
        let bottom = Double(photo.height)
        return PixelBox(
            minX: min(max(minX, 0), right),
            minY: min(max(minY, 0), bottom),
            maxX: min(max(maxX, 0), right),
            maxY: min(max(maxY, 0), bottom)
        )
    }

    func contains(x: Double, y: Double) -> Bool {
        x >= minX && x <= maxX && y >= minY && y <= maxY
    }
}
