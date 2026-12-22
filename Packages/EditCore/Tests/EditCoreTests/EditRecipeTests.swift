import EditCore
import Foundation
import Testing

@Test func newRecipeChangesNothing() {
    let recipe = EditRecipe()

    #expect(recipe.version == 1)
    #expect(recipe.light == LightEdit())
    #expect(recipe.light.brightness == 0)
    #expect(recipe.light.contrast == 0)
    #expect(recipe.light.warmth == 0)
    #expect(recipe.light.colour == 0)
}

@Test func recipeIsTheSameAfterSavingAndLoading() throws {
    var generator = SeededGenerator(seed: 1)
    for _ in 0..<1_000 {
        let recipe = randomRecipe(using: &generator)

        let saved = try JSONEncoder().encode(recipe)
        let loaded = try JSONDecoder().decode(EditRecipe.self, from: saved)

        #expect(loaded == recipe)
    }
}

@Test func extremeLightValuesSurviveSavingAndLoading() throws {
    let extremes = [
        -Double.greatestFiniteMagnitude, -1, -Double.leastNonzeroMagnitude, 0,
        Double.leastNonzeroMagnitude, 1, Double.greatestFiniteMagnitude,
    ]
    for value in extremes {
        var recipe = EditRecipe()
        recipe.light.brightness = value
        recipe.light.colour = -value

        let saved = try JSONEncoder().encode(recipe)
        let loaded = try JSONDecoder().decode(EditRecipe.self, from: saved)

        #expect(loaded == recipe)
    }
}

// Edits are saved next to the original photo, so a recipe saved today must still open
// after the code changes. This text is what version 1 of the app writes.
@Test func recipeSavedByVersionOneStillOpens() throws {
    let saved = #"""
        {"version":1,"light":{"brightness":0.5,"contrast":0,"warmth":-0.25,"colour":1}}
        """#

    let loaded = try JSONDecoder().decode(EditRecipe.self, from: Data(saved.utf8))

    var expected = EditRecipe()
    expected.light.brightness = 0.5
    expected.light.warmth = -0.25
    expected.light.colour = 1
    #expect(loaded == expected)
}

@Test func recipesWithDifferentLightAreNotEqual() {
    var brighter = EditRecipe()
    brighter.light.brightness = 0.1
    var warmer = EditRecipe()
    warmer.light.warmth = 0.1

    #expect(brighter != EditRecipe())
    #expect(brighter != warmer)
}

@Test func recipeSavedBeforeCropHasNoCrop() throws {
    let saved = #"{"version":1,"light":{"brightness":0,"contrast":0,"warmth":0,"colour":0}}"#

    let loaded = try JSONDecoder().decode(EditRecipe.self, from: Data(saved.utf8))

    #expect(loaded.crop == CropEdit())
}

@Test func cropSurvivesSavingAndLoading() throws {
    var recipe = EditRecipe()
    recipe.crop = CropEdit(choice: .story, area: Area(x: 0.2, y: 0, width: 0.4, height: 1))

    let loaded = try JSONDecoder().decode(EditRecipe.self, from: JSONEncoder().encode(recipe))

    #expect(loaded == recipe)
}

@Test func originalShapeIsThePhotosOwn() {
    let shape = CropChoice.original.shape(for: PixelSize(width: 4_032, height: 3_024))

    #expect(shape == CropShape(width: 4, height: 3))
}
