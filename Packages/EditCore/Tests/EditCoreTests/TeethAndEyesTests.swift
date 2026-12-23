import EditCore
import Foundation
import Testing

private let roundArea = MakeupOutline(
    edge: (0..<32).map { step in
        let angle = Double(step) / 32 * 2 * Double.pi
        return PixelPoint(x: 20 + 16 * cos(angle), y: 20 + 16 * sin(angle))
    },
    softEdge: 2)

/// A patch of 40 by 40 pixels: the left half in one colour, the right half in another.
private func halves(_ left: RGBColour, _ right: RGBColour) -> MakeupPatch {
    var pixels: [Float] = []
    for _ in 0..<40 {
        for column in 0..<40 {
            let colour = column < 20 ? left : right
            pixels += [Float(colour.red), Float(colour.green), Float(colour.blue), 1]
        }
    }
    return MakeupPatch(area: PixelRect(x: 0, y: 0, width: 40, height: 40), pixels: pixels)
}

private func colour(_ patch: MakeupPatch, x: Int, y: Int) -> OKLab {
    OKLab(linear: patch.colour(at: y * 40 + x))
}

private let yellowTeeth = RGBColour(hex: 0xE4D6AE).linear
private let gums = RGBColour(hex: 0xC2646C).linear

@Test func whiteningTakesTheYellowOutOfTheTeethButNotTheGums() throws {
    let patch = halves(yellowTeeth, gums)

    let (white, _) = try #require(TeethAndEyes.whitening(patch, inside: roundArea, amount: 1))

    let before = colour(patch, x: 10, y: 20)
    let after = colour(white, x: 10, y: 20)
    #expect(after.blueYellow < before.blueYellow * 0.6, "Less yellow")
    #expect(after.blueYellow > 0, "Still not blue-white, which would look artificial")
    #expect(after.lightness > before.lightness && after.lightness < 0.97)
    #expect(colour(white, x: 30, y: 20) == colour(patch, x: 30, y: 20), "The gums stay")
}

@Test(arguments: [0x9A4A50, 0xC97F86, 0xB07A70, 0xC8707A, 0xC2646C])
func whiteningLeavesLipsGumsAndTongueAlone(hex: Int) {
    let red = RGBColour(hex: hex).linear
    let patch = halves(red, red)

    let result = TeethAndEyes.whitening(patch, inside: roundArea, amount: 1)

    #expect(result == nil || result?.patch == patch)
}

@Test(arguments: monkSkinTones.indices)
func whiteningLeavesTheSkinAroundTheMouthAlone(tone: Int) throws {
    let skin = monkSkinTones[tone].linear
    let patch = halves(skin, skin)
    let mouth = MakeupOutline(
        edge: [
            PixelPoint(x: 4, y: 4), PixelPoint(x: 14, y: 4), PixelPoint(x: 14, y: 10),
            PixelPoint(x: 4, y: 10),
        ], softEdge: 1)

    let result = TeethAndEyes.whitening(patch, inside: mouth, amount: 1)

    for pixel in 0..<(40 * 40) where (result?.weights[pixel] ?? 0) == 0 {
        #expect(result.map { $0.patch.pixels[pixel * 4] == patch.pixels[pixel * 4] } ?? true)
    }
    #expect(result.map { $0.patch.pixels[30 * 40 * 4] == patch.pixels[30 * 40 * 4] } ?? true)
}

@Test func brighteningIsLimitedAndStaysInsideTheEye() throws {
    let white = RGBColour(hex: 0xE8E6E0).linear
    let patch = halves(white, white)

    let (bright, weights) = try #require(
        TeethAndEyes.brightening(patch, inside: roundArea, amount: 1))

    let lift = colour(bright, x: 20, y: 20).lightness - colour(patch, x: 20, y: 20).lightness
    #expect(lift > 0.03 && lift <= TeethAndEyes.largestEyeLift + 0.001)
    #expect(weights[0] == 0)
    #expect(bright.pixels[0..<4] == patch.pixels[0..<4], "Outside the eye stays")
}

@Test func redPupilBecomesDarkButABlueIrisStays() throws {
    let redPupil = RGBColour(hex: 0xC0201C).linear
    let blueIris = RGBColour(hex: 0x3A6EA5).linear
    let patch = halves(redPupil, blueIris)

    let (fixed, _) = try #require(TeethAndEyes.fixingRedEye(patch, inside: roundArea))

    let pupil = colour(fixed, x: 10, y: 20)
    #expect(pupil.greenRed < 0.02, "No more red")
    #expect(pupil.lightness < colour(patch, x: 10, y: 20).lightness * 0.6, "Dark like a pupil")
    #expect(colour(fixed, x: 30, y: 20) == colour(patch, x: 30, y: 20), "The blue iris stays")
}

@Test(arguments: monkSkinTones.indices)
func redEyeFixLeavesEverySkinToneAlone(tone: Int) {
    let skin = monkSkinTones[tone].linear
    let patch = halves(skin, skin)

    let result = TeethAndEyes.fixingRedEye(patch, inside: roundArea)

    #expect(result == nil || result?.patch == patch)
}

@Test func tappingTheMouthOpeningMeansTheTeeth() throws {
    let face = try #require(
        try openRecording(named: "made-up-face.json").olderFaceRequest.faces.first)
    let photo = PixelSize(width: 3_024, height: 4_032)

    let mouth = MakeupTap.at(Position(x: 0.5, y: 0.55), faces: [face], photo: photo)
    let lip = MakeupTap.at(Position(x: 0.5, y: 0.534), faces: [face], photo: photo)

    #expect(mouth?.onTeeth == true)
    #expect(lip?.onTeeth == false)
}

@Test func savedRetouchingFromBeforeTheTeethOpens() throws {
    let face = try #require(
        try openRecording(named: "made-up-face.json").olderFaceRequest.faces.first)
    var retouch = FaceRetouch(face: face)
    retouch.evenSkin = 0.4
    var saved =
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(retouch)) as? [String: Any]
    saved?["whitenTeeth"] = nil
    saved?["fixRedEyes"] = nil
    let data = try JSONSerialization.data(withJSONObject: saved ?? [:])

    let opened = try JSONDecoder().decode(FaceRetouch.self, from: data)

    #expect(opened == retouch)
}
