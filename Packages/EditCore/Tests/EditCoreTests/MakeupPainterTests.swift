import EditCore
import Foundation
import Testing

private let roundArea = MakeupOutline(
    edge: (0..<32).map { step in
        let angle = Double(step) / 32 * 2 * Double.pi
        return PixelPoint(x: 116 + 14 * cos(angle), y: 216 + 14 * sin(angle))
    },
    softEdge: 3)

/// A patch of 32 by 32 pixels in one skin tone, with a fine random texture.
private func texturedPatch(tone: RGBColour, seed: UInt64) -> MakeupPatch {
    var generator = SeededGenerator(seed: seed)
    var pixels: [Float] = []
    for _ in 0..<(32 * 32) {
        let grain = Double.random(in: 0.94...1.06, using: &generator)
        let pixel = tone.linear
        pixels += [
            Float(pixel.red * grain), Float(pixel.green * grain), Float(pixel.blue * grain), 1,
        ]
    }
    return MakeupPatch(area: PixelRect(x: 100, y: 200, width: 32, height: 32), pixels: pixels)
}

@Test(arguments: MakeupShades.shades(for: .lips) + MakeupShades.shades(for: .cheeks))
func lipstickAndBlushLeaveEveryPixelOutsideTheAreaUnchanged(shade: MakeupShade) throws {
    for (index, tone) in monkSkinTones.enumerated() {
        let patch = texturedPatch(tone: tone, seed: UInt64(index))

        let (painted, mask) = try MakeupPainter.painting(
            patch, inside: roundArea, with: MakeupChoice(shadeID: shade.id)
        ).get()

        for pixel in mask.weights.indices where mask.weights[pixel] == 0 {
            #expect(
                painted.pixels[pixel * 4..<pixel * 4 + 4] == patch.pixels[pixel * 4..<pixel * 4 + 4]
            )
        }
        #expect(painted != patch, "The area changes on tone \(index + 1)")
    }
}

@Test func textureSurvivesFullStrength() throws {
    let patch = texturedPatch(tone: monkSkinTones[7], seed: 9)
    let red = MakeupChoice(shadeID: "lips.red", strength: 1)

    let (painted, _) = try MakeupPainter.painting(patch, inside: roundArea, with: red).get()

    let middle = [15 * 32 + 15, 15 * 32 + 16, 16 * 32 + 15, 16 * 32 + 16]
    let before = middle.map { OKLab(linear: rgb(patch, $0)).lightness }
    let after = middle.map { OKLab(linear: rgb(painted, $0)).lightness }
    for index in 1..<middle.count {
        let differenceBefore = before[index] - before[0]
        let differenceAfter = after[index] - after[0]
        #expect(abs(differenceAfter - differenceBefore) < 0.001)
    }
}

@Test func unknownShadeChangesNothing() {
    let patch = texturedPatch(tone: monkSkinTones[2], seed: 1)

    let result = MakeupPainter.painting(
        patch, inside: roundArea, with: MakeupChoice(shadeID: "lips.removed"))

    #expect(throws: MakeupProblem.partNotFound) { try result.get() }
}

@Test func makeupMakesTheRecipeChangeSomething() throws {
    let recording = try openRecording(named: "made-up-face.json")
    let face = try #require(recording.olderFaceRequest.faces.first)
    var recipe = EditRecipe()

    recipe.makeup[face][.lips] = MakeupChoice(shadeID: "lips.rose")

    #expect(!recipe.changesNothing)
    #expect(recipe.makeup[face][.lips]?.shadeID == "lips.rose")
    let saved = try JSONEncoder().encode(recipe)
    #expect(try JSONDecoder().decode(EditRecipe.self, from: saved) == recipe)
}

@Test func removingTheLastShadeRemovesTheFace() throws {
    let recording = try openRecording(named: "made-up-face.json")
    let face = try #require(recording.olderFaceRequest.faces.first)
    var recipe = EditRecipe()
    recipe.makeup[face][.cheeks] = MakeupChoice(shadeID: "cheeks.peach")

    recipe.makeup[face][.cheeks] = nil

    #expect(recipe.makeup.faces.isEmpty)
    #expect(recipe.changesNothing)
}

private func rgb(_ patch: MakeupPatch, _ index: Int) -> RGBColour {
    RGBColour(
        red: Double(patch.pixels[index * 4]), green: Double(patch.pixels[index * 4 + 1]),
        blue: Double(patch.pixels[index * 4 + 2]))
}
