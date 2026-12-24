import Foundation
import Testing

@testable import EditCore

private let size = 200
private let faceWidth = 200.0

/// A round area of skin in the middle of the patch.
private let skinArea = MakeupOutline(
    edge: (0..<48).map { step in
        let angle = Double(step) / 48 * 2 * Double.pi
        return PixelPoint(x: 100 + 80 * cos(angle), y: 100 + 80 * sin(angle))
    },
    softEdge: 8)

/// Skin with broad blotches, as uneven skin has, and a fine random grain, as pores have.
private func unevenSkin(tone: RGBColour, seed: UInt64) -> MakeupPatch {
    var generator = SeededGenerator(seed: seed)
    var pixels: [Float] = []
    for row in 0..<size {
        for column in 0..<size {
            let blotch = 1 + 0.12 * sin(Double(column) / 9) * cos(Double(row) / 11)
            let grain = Double.random(in: 0.95...1.05, using: &generator)
            let scale = blotch * grain
            pixels += [
                Float(tone.red * scale), Float(tone.green * scale), Float(tone.blue * scale), 1,
            ]
        }
    }
    return MakeupPatch(area: PixelRect(x: 0, y: 0, width: size, height: size), pixels: pixels)
}

/// The energy of the fine detail and of the broad blotches in the middle of the skin, from
/// the green channel.
private func detailAndBlotches(of patch: MakeupPatch) -> (fine: Double, broad: Double) {
    let green = patch.channels[1]
    let broad = green.blurred(radius: 1)
    let smooth = green.blurred(radius: 20)
    var (fine, blotches) = (0.0, 0.0)
    for row in 50..<150 {
        for column in 50..<150 {
            let index = row * size + column
            fine += pow(green.values[index] - broad.values[index], 2)
            blotches += pow(broad.values[index] - smooth.values[index], 2)
        }
    }
    return (fine, blotches)
}

@Test(arguments: monkSkinTones.indices)
func evenSkinKeepsTheFineDetailOnEveryTone(tone: Int) throws {
    let patch = unevenSkin(tone: monkSkinTones[tone].linear, seed: UInt64(tone))

    let (even, _) = try #require(
        SkinRetoucher.evening(patch, inside: skinArea, faceWidth: faceWidth, amount: 1))

    let before = detailAndBlotches(of: patch)
    let after = detailAndBlotches(of: even)
    #expect(after.fine >= before.fine * 0.6, "At least 60% of the fine detail remains")
    #expect(after.broad <= before.broad * 0.6, "The blotches are clearly evened out")
}

@Test func evenSkinLeavesEverythingOutsideTheSkinUnchanged() throws {
    let patch = unevenSkin(tone: monkSkinTones[5].linear, seed: 1)

    let (even, weights) = try #require(
        SkinRetoucher.evening(patch, inside: skinArea, faceWidth: faceWidth, amount: 1))

    for pixel in weights.indices where weights[pixel] == 0 {
        #expect(even.pixels[pixel * 4..<pixel * 4 + 4] == patch.pixels[pixel * 4..<pixel * 4 + 4])
    }
    #expect(weights[0] == 0)
}

@Test func evenSkinAtZeroChangesNothing() {
    let patch = unevenSkin(tone: monkSkinTones[0].linear, seed: 2)

    #expect(SkinRetoucher.evening(patch, inside: skinArea, faceWidth: faceWidth, amount: 0) == nil)
}

@Test(arguments: monkSkinTones.indices)
func darkCirclesMoveTowardsTheCheekOnEveryTone(tone: Int) throws {
    let skin = monkSkinTones[tone].linear
    let shadow = RGBColour(red: skin.red * 0.7, green: skin.green * 0.68, blue: skin.blue * 0.75)
    var pixels: [Float] = []
    for row in 0..<size {
        for _ in 0..<size {
            let colour = row < 60 ? shadow : skin
            pixels += [Float(colour.red), Float(colour.green), Float(colour.blue), 1]
        }
    }
    let patch = MakeupPatch(area: PixelRect(x: 0, y: 0, width: size, height: size), pixels: pixels)
    let under = MakeupOutline(edge: rectangle(20, 10, 160, 40), softEdge: 4)
    let cheek = MakeupOutline(edge: rectangle(20, 110, 160, 60), softEdge: 4)

    let (lifted, weights) = try #require(
        SkinRetoucher.lifting(patch, under: under, cheek: cheek, amount: 1))

    let middle = (30 * size + 100)
    let before = OKLab(linear: patch.colour(at: middle)).distance(to: OKLab(linear: skin))
    let after = OKLab(linear: lifted.colour(at: middle)).distance(to: OKLab(linear: skin))
    #expect(after < before * 0.4, "Tone \(tone + 1): the dark circle is lighter")
    #expect(after > 0, "It never becomes exactly the cheek, so it looks natural")
    #expect(weights[150 * size + 100] == 0, "The cheek itself stays")
}

private func rectangle(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> [PixelPoint]
{
    [
        PixelPoint(x: x, y: y), PixelPoint(x: x + width, y: y),
        PixelPoint(x: x + width, y: y + height), PixelPoint(x: x, y: y + height),
    ]
}

@Test func faceHasSkinAndAreasUnderTheEyes() throws {
    let face = try #require(
        try openRecording(named: "made-up-face.json").olderFaceRequest.faces.first)
    let photo = PixelSize(width: 3_024, height: 4_032)
    let areas = SkinAreas(face: face, photo: photo)
    let skin = try #require(areas.skin)
    func covered(_ x: Double, _ y: Double) -> Double {
        let point = Position(x: x, y: y).pixels(on: photo)
        return skin.coverage(x: Int(point.x), y: Int(point.y))
    }

    #expect(covered(0.42, 0.45) == 1, "The cheek is skin")
    #expect(covered(0.5, 0.29) > 0, "The forehead is skin")
    #expect(covered(0.44, 0.38) == 0, "The eye is not")
    #expect(covered(0.44, 0.343) == 0, "The eyebrow is not")
    #expect(covered(0.5, 0.55) == 0, "The mouth is not")
    #expect(areas.underEyes.count == 2)
    #expect(areas.pupils.count == 2)
}
