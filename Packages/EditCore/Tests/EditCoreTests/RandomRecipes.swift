import EditCore

/// Random numbers that come out the same in every run, so a failing random test can be repeated.
///
/// This is the SplitMix64 method, written from its published description.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

/// A recipe with random light settings.
///
/// Each slider takes one of only three positions, so the same recipe comes up again now and
/// then, the way a user may move a slider back to where it was.
func randomRecipe(using generator: inout SeededGenerator) -> EditRecipe {
    let positions = [-0.5, 0, 0.5]
    var recipe = EditRecipe()
    recipe.light.brightness = positions.randomElement(using: &generator) ?? 0
    recipe.light.contrast = positions.randomElement(using: &generator) ?? 0
    recipe.light.warmth = positions.randomElement(using: &generator) ?? 0
    recipe.light.colour = positions.randomElement(using: &generator) ?? 0
    return recipe
}
