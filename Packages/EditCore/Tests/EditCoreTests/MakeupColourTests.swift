import EditCore
import Foundation
import Testing

// The skin colours are the ten shades of the Monk Skin Tone Scale by Ellis Monk,
// skintone.google, used under CC BY 4.0.
let monkSkinTones: [RGBColour] = [
    0xF6EDE4, 0xF3E7DB, 0xF7EAD0, 0xEADABA, 0xD7BD96, 0xA07E56, 0x825C43, 0x604134, 0x3A312A,
    0x292420,
].map { RGBColour(hex: $0) }

/// Every shade on every skin tone, at the start strength.
private let everyShadeOnEveryTone = MakeupShades.all.flatMap { shade in
    monkSkinTones.indices.map { (shade.id, $0) }
}

@Test(arguments: everyShadeOnEveryTone)
func startStrengthIsVisibleButSubtle(shadeID: String, tone: Int) throws {
    let shade = try #require(MakeupShades.all.first { $0.id == shadeID })
    let skin = OKLab(linear: monkSkinTones[tone].linear)
    let target = OKLab(linear: shade.colour.linear)

    let shift = MakeupColour.shift(from: skin, to: target, strength: MakeupChoice.startStrength)
    let result = OKLab(linear: MakeupColour.applying(shift, to: monkSkinTones[tone].linear))

    let change = result.distance(to: skin)
    if weightedDistance(skin, target) >= MakeupColour.subtleChange.lowerBound {
        #expect(change >= MakeupColour.subtleChange.lowerBound - 0.001)
    }
    #expect(change <= MakeupColour.subtleChange.upperBound + 0.001)
    #expect(
        result.distance(to: target) < skin.distance(to: target), "The colour moves to the shade")
}

@Test func zeroStrengthChangesNothing() {
    let skin = OKLab(linear: monkSkinTones[5].linear)
    let red = OKLab(linear: RGBColour(hex: 0xB3122E).linear)

    let shift = MakeupColour.shift(from: skin, to: red, strength: 0)

    #expect(shift == OKLab(lightness: 0, greenRed: 0, blueYellow: 0))
}

@Test func fullStrengthNeverGoesPastTheShade() {
    for tone in monkSkinTones {
        for shade in MakeupShades.all {
            let skin = OKLab(linear: tone.linear)
            let target = OKLab(linear: shade.colour.linear)

            let shift = MakeupColour.shift(from: skin, to: target, strength: 1)

            let moved = OKLab(
                lightness: skin.lightness + shift.lightness,
                greenRed: skin.greenRed + shift.greenRed,
                blueYellow: skin.blueYellow + shift.blueYellow)
            #expect(weightedDistance(moved, target) <= weightedDistance(skin, target) + 0.000_1)
        }
    }
}

@Test func texturePixelsKeepTheirDifferenceFromEachOther() {
    let shift = MakeupColour.shift(
        from: OKLab(linear: monkSkinTones[6].linear),
        to: OKLab(linear: RGBColour(hex: 0x8E2F4F).linear), strength: 0.5)
    let darker = monkSkinTones[7].linear
    let lighter = monkSkinTones[5].linear

    let movedDarker = OKLab(linear: MakeupColour.applying(shift, to: darker))
    let movedLighter = OKLab(linear: MakeupColour.applying(shift, to: lighter))

    let before = OKLab(linear: lighter).lightness - OKLab(linear: darker).lightness
    let after = movedLighter.lightness - movedDarker.lightness
    #expect(abs(after - before) < 0.000_1, "Shadows and shine survive")
}

@Test func colourSurvivesTheTripThroughOKLab() {
    var generator = SeededGenerator(seed: 5)
    for _ in 0..<1_000 {
        let colour = RGBColour(
            red: Double.random(in: 0...1, using: &generator),
            green: Double.random(in: 0...1, using: &generator),
            blue: Double.random(in: 0...1, using: &generator))

        let back = OKLab(linear: colour).linear

        #expect(abs(back.red - colour.red) < 0.000_01)
        #expect(abs(back.green - colour.green) < 0.000_01)
        #expect(abs(back.blue - colour.blue) < 0.000_01)
    }
}

@Test func everyPartHasShades() {
    for part in MakeupPart.allCases {
        #expect(!MakeupShades.shades(for: part).isEmpty)
    }
    #expect(Set(MakeupShades.all.map(\.id)).count == MakeupShades.all.count)
}

/// The distance the shift works with, where lightness counts half.
private func weightedDistance(_ first: OKLab, _ second: OKLab) -> Double {
    let lightness = (first.lightness - second.lightness) * MakeupColour.lightnessShare
    let greenRed = first.greenRed - second.greenRed
    let blueYellow = first.blueYellow - second.blueYellow
    return (lightness * lightness + greenRed * greenRed + blueYellow * blueYellow).squareRoot()
}
