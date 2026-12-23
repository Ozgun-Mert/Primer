import EditCore
import Foundation
import Testing

private let skin = RGBColour(hex: 0x825C43).linear
private let hair = RGBColour(hex: 0x1A1512).linear

/// A square patch of 40 by 40 pixels with a round outline in its middle.
private let circle = MakeupOutline(
    edge: (0..<32).map { step in
        let angle = Double(step) / 32 * 2 * Double.pi
        return PixelPoint(x: 20 + 18 * cos(angle), y: 20 + 18 * sin(angle))
    },
    softEdge: 3)

private func patch(_ colour: (Int, Int) -> RGBColour) -> MakeupPatch {
    var pixels: [Float] = []
    for row in 0..<40 {
        for column in 0..<40 {
            let pixel = colour(column, row)
            pixels += [Float(pixel.red), Float(pixel.green), Float(pixel.blue), 1]
        }
    }
    return MakeupPatch(area: PixelRect(x: 0, y: 0, width: 40, height: 40), pixels: pixels)
}

@Test func hairAcrossTheAreaIsSkipped() throws {
    let piece = patch { column, _ in (14..<18).contains(column) ? hair : skin }

    let mask = try piece.mask(for: circle).get()

    #expect(mask.weights[20 * 40 + 16] == 0, "A hair pixel gets no makeup")
    #expect(mask.weights[20 * 40 + 24] == 1, "A skin pixel gets all of it")
    #expect(mask.average.distance(to: OKLab(linear: skin)) < 0.001)
}

@Test func shadingIsNotSkipped() throws {
    let shadow = RGBColour(red: skin.red * 0.7, green: skin.green * 0.7, blue: skin.blue * 0.7)
    let piece = patch { _, row in row < 20 ? skin : shadow }

    let mask = try piece.mask(for: circle).get()

    #expect(mask.weights[30 * 40 + 20] == 1)
}

@Test func pixelsOutsideTheOutlineGetNothing() throws {
    let mask = try patch { _, _ in skin }.mask(for: circle).get()

    #expect(mask.weights[0] == 0)
    #expect(mask.weights[20 * 40 + 1] == 0)
}

@Test func coveredAreaIsSaidInsteadOfPainted() {
    let colours = [skin, hair, RGBColour(hex: 0x3060C0).linear]
    let piece = patch { column, row in colours[(column / 3 + row / 3) % 3] }

    #expect(throws: MakeupProblem.covered) { try piece.mask(for: circle).get() }
}
