import EditCore
import Testing

@Test func thereAreSixLooksFromNaturalToBold() {
    #expect(MakeupLooks.all.map(\.id) == ["natural", "soft", "fresh", "glam", "evening", "bold"])
}

@Test(arguments: MakeupLooks.all)
func everyLookStartsSubtle(look: MakeupLook) {
    for choice in look.choices(at: MakeupLook.startStrength) {
        #expect(choice.shade != nil, "\(choice.shadeID) is a real shade")
        #expect(choice.strength > 0 && choice.strength <= MakeupChoice.startStrength)
    }
    #expect(Set(look.parts.compactMap { $0.shade?.part }).count == look.parts.count)
}

@Test(arguments: MakeupLooks.all)
func everyLookStaysSubtleOnEveryTone(look: MakeupLook) {
    for tone in monkSkinTones {
        let skin = OKLab(linear: tone.linear)
        for choice in look.choices(at: MakeupLook.startStrength) {
            let shade = OKLab(linear: choice.shade?.colour.linear ?? tone.linear)

            let shift = MakeupColour.shift(from: skin, to: shade, strength: choice.strength)

            let size = shift.distance(to: OKLab(lightness: 0, greenRed: 0, blueYellow: 0))
            #expect(size <= MakeupColour.subtleChange.upperBound + 0.001)
        }
    }
}

@Test func oneSliderMovesEveryPartOfTheLook() throws {
    let look = try #require(MakeupLooks.all.last)

    let start = look.choices(at: MakeupLook.startStrength)
    let full = look.choices(at: 1)

    for (before, after) in zip(start, full) {
        #expect(after.strength > before.strength)
        #expect(after.strength <= 1)
    }
}

@Test func changingAPartByHandEndsTheLook() throws {
    let face = try #require(
        try openRecording(named: "made-up-face.json").olderFaceRequest.faces.first)
    var makeup = MakeupEdit()
    var faceMakeup = makeup[face]
    faceMakeup.apply(MakeupLooks.all[0])
    makeup[face] = faceMakeup

    makeup[lookStrength: face] = 1
    #expect(makeup[lookStrength: face] == 1)
    #expect(makeup[face][.lips]?.strength == 0.6)

    makeup[face][.lips] = MakeupChoice(shadeID: "lips.red")
    #expect(makeup[face].look == nil)
    #expect(makeup[lookStrength: face] == 0)
}
