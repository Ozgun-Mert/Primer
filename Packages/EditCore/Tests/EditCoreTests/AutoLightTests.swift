import EditCore
import Foundation
import Testing

// The skin colours are the ten shades of the Monk Skin Tone Scale by Ellis Monk,
// skintone.google, used under CC BY 4.0.
private let monkSkinTones: [(UInt8, UInt8, UInt8)] = [
    (0xF6, 0xED, 0xE4), (0xF3, 0xE7, 0xDB), (0xF7, 0xEA, 0xD0), (0xEA, 0xDA, 0xBA),
    (0xD7, 0xBD, 0x96), (0xA0, 0x7E, 0x56), (0x82, 0x5C, 0x43), (0x60, 0x41, 0x34),
    (0x3A, 0x31, 0x2A), (0x29, 0x24, 0x20),
]

@Test func wellExposedNeutralPhotoNeedsAlmostNothing() {
    let picture = PictureStatistics(rgb: gradient(from: 10, to: 245, red: 1, blue: 1))

    let light = AutoLight.settings(for: picture)

    #expect(abs(light.brightness) < 0.1)
    #expect(light.contrast == 0)
    #expect(abs(light.warmth) < 0.05)
}

@Test func darkPhotoGetsLighterButNotTooMuch() {
    let picture = PictureStatistics(rgb: gradient(from: 0, to: 90, red: 1, blue: 1))

    let light = AutoLight.settings(for: picture)

    #expect(light.brightness > 0)
    #expect(light.brightness <= 0.5)
}

@Test func flatPhotoGetsMoreContrast() {
    let picture = PictureStatistics(rgb: gradient(from: 90, to: 170, red: 1, blue: 1))

    #expect(AutoLight.settings(for: picture).contrast > 0)
}

@Test func blueCastIsWarmed() {
    let blue = PictureStatistics(rgb: gradient(from: 40, to: 220, red: 0.85, blue: 1.15))

    #expect(AutoLight.settings(for: blue).warmth > 0)
}

@Test func orangeCastIsLeftAloneSoSkinIsNeverCooled() {
    let orange = PictureStatistics(rgb: gradient(from: 40, to: 220, red: 1.15, blue: 0.85))

    #expect(AutoLight.settings(for: orange).warmth == 0)
}

@Test(arguments: 0..<10)
func portraitOfEverySkinToneKeepsItsColour(shade: Int) {
    // Two thirds skin, one third neutral grey background.
    let skin = monkSkinTones[shade]
    var bytes: [UInt8] = []
    for _ in 0..<2_000 {
        bytes += [skin.0, skin.1, skin.2]
    }
    for _ in 0..<1_000 {
        bytes += [128, 128, 128]
    }

    let light = AutoLight.settings(for: PictureStatistics(rgb: bytes))

    #expect(abs(light.warmth) < 0.05, "Auto must not cool down skin as if it were a colour cast")
    #expect(abs(light.brightness) <= 0.5)
}

@Test func middleSlidersChangeNothing() {
    let light = LightEdit()

    #expect(light.isUnchanged)
    #expect(light.exposureStops == 0)
    #expect(light.contrastFactor == 1)
    #expect(light.warmthFactors == (1, 1))
    #expect(light.vibrance == 0)
}

@Test func autoAndSlidersAddUpWithinTheRange() {
    var recipe = EditRecipe()
    recipe.auto = AutoEdit(
        light: LightEdit(brightness: 0.4, contrast: 0, warmth: 0, colour: 0), turn: 0)
    recipe.light.brightness = 0.8

    #expect(recipe.combinedLight.brightness == 1)
}

@Test func smallAndLargeTiltsAreLeftAlone() {
    let degree = Double.pi / 180

    #expect(Straightening.turn(forHorizonAngle: 0.2 * degree) == 0)
    #expect(Straightening.turn(forHorizonAngle: 25 * degree) == 0)
    #expect(Straightening.turn(forHorizonAngle: 3 * degree) == -3 * degree)
}

@Test func turnedPhotoIsEnlargedJustEnoughToCoverItsFrame() {
    #expect(Straightening.enlargement(for: 0, width: 4_000, height: 3_000) == 1)

    let turn = 5 * Double.pi / 180
    let enlargement = Straightening.enlargement(for: turn, width: 4_000, height: 3_000)

    // The frame's corner, turned back, lands exactly on the turned photo's edge or inside it.
    let cornerX = 2_000 * cos(turn) + 1_500 * sin(turn)
    let cornerY = 2_000 * sin(turn) + 1_500 * cos(turn)
    #expect(cornerX <= 2_000 * enlargement + 0.001)
    #expect(cornerY <= 1_500 * enlargement + 0.001)
    #expect(enlargement < 1.2)
}

@Test func recipeWithAutoAndFilterSurvivesSavingAndLoading() throws {
    var recipe = EditRecipe()
    recipe.auto = AutoEdit(
        light: LightEdit(brightness: 0.2, contrast: 0.1, warmth: -0.1, colour: 0), turn: 0.03)
    recipe.filter = FilterEdit(look: .retro, strength: 0.4)

    let loaded = try JSONDecoder().decode(EditRecipe.self, from: JSONEncoder().encode(recipe))

    #expect(loaded == recipe)
}

/// A grey ramp of 256 steps between two tones, with red and blue scaled to make a cast.
private func gradient(from dark: Int, to light: Int, red: Double, blue: Double) -> [UInt8] {
    var bytes: [UInt8] = []
    for step in 0..<256 {
        let tone = Double(dark) + Double(light - dark) * Double(step) / 255
        bytes += [
            UInt8(min(tone * red, 255)), UInt8(min(tone, 255)), UInt8(min(tone * blue, 255)),
        ]
    }
    return bytes
}

@Test func filterWithoutStrengthChangesNothing() {
    var recipe = EditRecipe()
    recipe.filter = FilterEdit(look: .vivid, strength: 0)

    #expect(recipe.changesNothing)

    recipe.filter?.strength = 0.1
    #expect(!recipe.changesNothing)
}
