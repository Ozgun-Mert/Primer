import EditCore
import Foundation
import Testing

/// Task 8.2: the search runs on a small copy, the pieces are copied at full size, and every
/// pixel outside the gap stays unchanged.
struct ObjectRemoverTests {
    /// A large piece, so the search really runs on a smaller copy.
    static let side = 240

    static func stripes() -> MakeupPatch {
        var pixels: [Float] = []
        for _ in 0..<side {
            for column in 0..<side {
                let value: Float = column / 12 % 2 == 0 ? 0.15 : 0.85
                pixels += [value, value, value, 1]
            }
        }
        return MakeupPatch(area: PixelRect(x: 0, y: 0, width: side, height: side), pixels: pixels)
    }

    static func gap() -> [Bool] {
        let shape = GapShape(points: [PixelPoint(x: 120, y: 120)], radius: 24)
        return shape.mask(in: PixelRect(x: 0, y: 0, width: side, height: side))
    }

    @Test func stripesContinueAtFullSize() {
        let original = Self.stripes()
        let gap = Self.gap()
        var covered = original
        for index in gap.indices where gap[index] {
            covered.pixels.replaceSubrange((index * 4)..<(index * 4 + 3), with: [4, 0, 4])
        }
        let (removed, weights) = ObjectRemover.removing(gap: gap, from: covered)

        var wrong = 0
        for index in gap.indices {
            if gap[index] {
                #expect(weights[index] == 1)
                if abs(removed.pixels[index * 4] - original.pixels[index * 4]) > 0.1 { wrong += 1 }
            } else {
                #expect(weights[index] == 0)
                #expect(removed.pixels[index * 4] == original.pixels[index * 4])
            }
        }
        let gapSize = gap.filter { $0 }.count
        // Seams between pieces may blend a few pixels of a stripe's edge.
        #expect(Double(wrong) < Double(gapSize) * 0.05, "\(wrong) of \(gapSize) pixels are off")
    }

    @Test func circleCoversItsInside() {
        let points = (0..<24).map { step in
            let angle = Double(step) / 23 * 2 * Double.pi
            return PixelPoint(x: 100 + 50 * cos(angle), y: 100 + 50 * sin(angle))
        }
        let shape = GapShape(points: points, radius: 3)
        #expect(shape.isClosed)
        #expect(shape.contains(PixelPoint(x: 100, y: 100)), "The inside of the circle goes")
        #expect(!shape.contains(PixelPoint(x: 160, y: 100)))
        #expect(shape.contains(PixelPoint(x: 151, y: 100)), "The line itself goes")
    }

    @Test func brushedLineCoversOnlyNearIt() {
        let shape = GapShape(
            points: [PixelPoint(x: 10, y: 10), PixelPoint(x: 90, y: 10)], radius: 4)
        #expect(!shape.isClosed)
        #expect(shape.contains(PixelPoint(x: 50, y: 13)))
        #expect(!shape.contains(PixelPoint(x: 50, y: 20)))
    }

    @Test func largeAreasCantBeRemoved() {
        let photo = PixelSize(width: 4_000, height: 3_000)
        let small = RemovedArea(path: [Position(x: 0.5, y: 0.5)])
        #expect(small.isRemovable(on: photo))
        let corners = [(0.1, 0.1), (0.6, 0.1), (0.6, 0.6), (0.1, 0.6), (0.1, 0.12)]
        let large = RemovedArea(path: corners.map { Position(x: $0.0, y: $0.1) })
        #expect(!large.isRemovable(on: photo), "A quarter of the photo is too much")
    }

    @Test func removalSurvivesSavingAndLoading() throws {
        var recipe = EditRecipe()
        recipe.removals = [
            RemovedArea(path: [Position(x: 0.2, y: 0.3), Position(x: 0.25, y: 0.3)])
        ]
        #expect(!recipe.changesNothing)
        let loaded = try JSONDecoder().decode(EditRecipe.self, from: JSONEncoder().encode(recipe))
        #expect(loaded == recipe)
    }
}
