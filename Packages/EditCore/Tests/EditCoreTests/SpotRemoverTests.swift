import EditCore
import Foundation
import Testing

/// A patch of 80 by 80 pixels of skin with a fine grain, a darker spot of radius 4 in its middle,
/// and, if asked, a dark eye-like area to its left.
private func skinWithSpot(tone: RGBColour, eyeOnTheLeft: Bool = false) -> MakeupPatch {
    var generator = SeededGenerator(seed: 3)
    let spot = RGBColour(red: tone.red * 0.45, green: tone.green * 0.3, blue: tone.blue * 0.3)
    var pixels: [Float] = []
    for row in 0..<80 {
        for column in 0..<80 {
            let grain = Double.random(in: 0.96...1.04, using: &generator)
            let distance = PixelPoint(x: Double(column) + 0.5, y: Double(row) + 0.5)
                .distance(to: PixelPoint(x: 40, y: 40))
            var colour = distance <= 4 ? spot : tone
            if eyeOnTheLeft && column < 34 && abs(row - 40) < 8 {
                colour = RGBColour(red: 0.02, green: 0.02, blue: 0.03)
            }
            pixels += [
                Float(colour.red * grain), Float(colour.green * grain), Float(colour.blue * grain),
                1,
            ]
        }
    }
    return MakeupPatch(area: PixelRect(x: 0, y: 0, width: 80, height: 80), pixels: pixels)
}

private func averageColour(of patch: MakeupPatch, within radius: Double) -> OKLab {
    var sum = (0.0, 0.0, 0.0)
    var count = 0.0
    for row in 0..<80 {
        for column in 0..<80
        where PixelPoint(x: Double(column) + 0.5, y: Double(row) + 0.5)
            .distance(to: PixelPoint(x: 40, y: 40)) <= radius
        {
            let index = (row * 80 + column) * 4
            let colour = OKLab(
                linear: RGBColour(
                    red: Double(patch.pixels[index]), green: Double(patch.pixels[index + 1]),
                    blue: Double(patch.pixels[index + 2])))
            sum.0 += colour.lightness
            sum.1 += colour.greenRed
            sum.2 += colour.blueYellow
            count += 1
        }
    }
    return OKLab(lightness: sum.0 / count, greenRed: sum.1 / count, blueYellow: sum.2 / count)
}

@Test(arguments: monkSkinTones.indices)
func tappedSpotDisappearsOnEverySkinTone(tone: Int) throws {
    let skin = monkSkinTones[tone].linear
    let patch = skinWithSpot(tone: skin)

    let (fixed, _) = try #require(
        SpotRemover.removing(spotAt: PixelPoint(x: 40, y: 40), radius: 5, from: patch))

    let spotBefore = averageColour(of: patch, within: 4).distance(to: OKLab(linear: skin))
    let spotAfter = averageColour(of: fixed, within: 4).distance(to: OKLab(linear: skin))
    #expect(spotAfter < 0.02, "Tone \(tone + 1): the spot looks like the skin around it")
    #expect(spotAfter < spotBefore / 4)
}

@Test func pixelsFurtherAwayStayUnchanged() throws {
    let patch = skinWithSpot(tone: monkSkinTones[4].linear)

    let (fixed, weights) = try #require(
        SpotRemover.removing(spotAt: PixelPoint(x: 40, y: 40), radius: 5, from: patch))

    for row in 0..<80 {
        for column in 0..<80 {
            let index = row * 80 + column
            let distance = PixelPoint(x: Double(column) + 0.5, y: Double(row) + 0.5)
                .distance(to: PixelPoint(x: 40, y: 40))
            guard distance > 5 * SpotRemover.blendShare else { continue }
            #expect(weights[index] == 0)
            #expect(
                fixed.pixels[index * 4..<index * 4 + 4] == patch.pixels[index * 4..<index * 4 + 4])
        }
    }
}

@Test func cleanSkinIsCopiedInsteadOfTheEyeBeside() throws {
    let skin = monkSkinTones[2].linear
    let patch = skinWithSpot(tone: skin, eyeOnTheLeft: true)

    let (fixed, _) = try #require(
        SpotRemover.removing(spotAt: PixelPoint(x: 40, y: 40), radius: 5, from: patch))

    #expect(averageColour(of: fixed, within: 4).distance(to: OKLab(linear: skin)) < 0.02)
}

@Test func spotTooCloseToTheEdgeOfThePatchIsLeftAlone() {
    let patch = skinWithSpot(tone: monkSkinTones[0].linear)

    let result = SpotRemover.removing(spotAt: PixelPoint(x: 40, y: 40), radius: 30, from: patch)

    #expect(result == nil)
}

@Test func spotOnAFaceIsSizedToTheFace() throws {
    let face = try #require(
        try openRecording(named: "made-up-face.json").olderFaceRequest.faces.first)
    let photo = PixelSize(width: 3_024, height: 4_032)

    let onFace = SpotFix.tapped(at: Position(x: 0.45, y: 0.45), faces: [face], photo: photo)
    let elsewhere = SpotFix.tapped(at: Position(x: 0.1, y: 0.9), faces: [face], photo: photo)

    #expect(abs(onFace.radius - face.box.width * 0.02) < 1e-12)
    #expect(abs(elsewhere.radius - 0.008) < 1e-12, "Away from faces it follows the photo")
    var recipe = EditRecipe()
    recipe.retouch.spots.append(onFace)
    #expect(!recipe.changesNothing)
}
