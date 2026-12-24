import EditCore
import Foundation
import Testing

/// Task 8.1: a gap is filled from the rest of the picture, so that stripes continue across it
/// and a plain area shows no trace of it.
struct PatchFillTests {
    static let side = 48

    /// A square picture whose grey comes from the given rule, with the gap in the middle.
    static func picture(_ grey: (Int, Int) -> Float) -> MakeupPatch {
        var pixels: [Float] = []
        for row in 0..<side {
            for column in 0..<side {
                let value = grey(column, row)
                pixels += [value, value, value, 1]
            }
        }
        return MakeupPatch(area: PixelRect(x: 0, y: 0, width: side, height: side), pixels: pixels)
    }

    /// A square gap of the given size in the middle.
    static func gap(size: Int) -> [Bool] {
        let start = (side - size) / 2
        return (0..<(side * side)).map { index in
            let (column, row) = (index % side, index / side)
            return (start..<(start + size)).contains(column)
                && (start..<(start + size)).contains(row)
        }
    }

    /// Covers the gap with a bright object, so a fill that copies it would show.
    static func withObject(_ picture: MakeupPatch, gap: [Bool]) -> MakeupPatch {
        var covered = picture
        for index in gap.indices where gap[index] {
            covered.pixels.replaceSubrange((index * 4)..<(index * 4 + 3), with: [5, 0, 5])
        }
        return covered
    }

    @Test(arguments: [true, false])
    func stripesContinueAcrossTheGap(upright: Bool) {
        // Stripes four pixels wide, standing or lying.
        let stripe: (Int, Int) -> Float = { column, row in
            (upright ? column : row) / 4 % 2 == 0 ? 0.1 : 0.9
        }
        let original = Self.picture(stripe)
        let gap = Self.gap(size: 12)
        let (filled, _) = PatchFill(picture: Self.withObject(original, gap: gap), gap: gap).filled()
        var wrong = 0
        for index in gap.indices where gap[index] {
            if abs(filled.pixels[index * 4] - original.pixels[index * 4]) > 0.05 { wrong += 1 }
        }
        #expect(wrong == 0, "\(wrong) pixels of the gap break the stripes")
    }

    @Test func slantedStripesContinueAcrossTheGap() {
        let original = Self.picture { column, row in (column + row) / 4 % 2 == 0 ? 0.1 : 0.9 }
        let gap = Self.gap(size: 12)
        let (filled, _) = PatchFill(picture: Self.withObject(original, gap: gap), gap: gap).filled()
        let wrong = gap.indices.filter { index in
            gap[index] && abs(filled.pixels[index * 4] - original.pixels[index * 4]) > 0.05
        }
        #expect(wrong.isEmpty, "\(wrong.count) pixels of the gap break the stripes")
    }

    @Test func plainAreaLeavesNoTrace() {
        var generator = SeededGenerator(seed: 8)
        let noise = (0..<(Self.side * Self.side)).map { _ in
            Float.random(in: 0.48...0.52, using: &generator)
        }
        let original = Self.picture { column, row in noise[row * Self.side + column] }
        let gap = Self.gap(size: 14)
        let (filled, _) = PatchFill(picture: Self.withObject(original, gap: gap), gap: gap).filled()
        for index in gap.indices where gap[index] {
            #expect((0.48...0.52).contains(filled.pixels[index * 4]))
        }
    }

    @Test func edgeContinuesStraightAcrossTheGap() {
        // Dark above, bright below, with the gap across the line between them.
        let original = Self.picture { _, row in row < Self.side / 2 ? 0.2 : 0.8 }
        let gap = Self.gap(size: 12)
        let (filled, _) = PatchFill(picture: Self.withObject(original, gap: gap), gap: gap).filled()
        for index in gap.indices where gap[index] {
            #expect(abs(filled.pixels[index * 4] - original.pixels[index * 4]) < 0.05)
        }
    }

    @Test func pixelsOutsideTheGapStayAndSourcesPointOutside() {
        let original = Self.picture { column, row in Float((column * 7 + row * 3) % 10) / 10 }
        let gap = Self.gap(size: 10)
        let (filled, sources) = PatchFill(picture: Self.withObject(original, gap: gap), gap: gap)
            .filled()
        for index in gap.indices {
            if gap[index] {
                let (column, row) = (index % Self.side, index / Self.side)
                let from = (row + sources[index].y) * Self.side + column + sources[index].x
                #expect(!gap[from], "A filled pixel comes from outside the gap")
            } else {
                #expect(filled.pixels[index * 4] == original.pixels[index * 4])
                #expect(sources[index] == .none)
            }
        }
    }
}
