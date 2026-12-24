import EditCore
import Foundation
import Testing

@Test func newBackgroundChangesNothing() {
    #expect(!BackgroundEdit().isVisible)
    #expect(BackgroundEdit().blurShare == nil)
    #expect(EditRecipe().changesNothing)
}

@Test func blurChangesTheRecipe() {
    var recipe = EditRecipe()
    recipe.background = BackgroundEdit(choice: .blur)
    #expect(recipe.background.isVisible)
    #expect(!recipe.changesNothing)
    let share = recipe.background.blurShare ?? 0
    #expect(abs(share - BackgroundEdit.startBlur * BackgroundEdit.largestBlurShare) < 1e-9)
}

@Test func blurAtNoStrengthChangesNothing() {
    var recipe = EditRecipe()
    recipe.background = BackgroundEdit(choice: .blur)
    recipe.background.blurStrength = 0
    #expect(recipe.changesNothing)
}

@Test func backgroundSurvivesSavingAndLoading() throws {
    var recipe = EditRecipe()
    recipe.background = BackgroundEdit(choice: .blur)
    recipe.background.blurStrength = 0.8
    let loaded = try JSONDecoder().decode(
        EditRecipe.self, from: JSONEncoder().encode(recipe))
    #expect(loaded == recipe)
}

@Test func recipeSavedBeforeBackgroundKeepsItsBackground() throws {
    let saved = #"{"version":1,"light":{"brightness":0,"contrast":0,"warmth":0,"colour":0}}"#
    let loaded = try JSONDecoder().decode(EditRecipe.self, from: Data(saved.utf8))
    #expect(loaded.background == BackgroundEdit())
}

@Test func colourAndPhotoChangeTheRecipe() throws {
    for choice in [BackgroundChoice.colour(.skyBlue), .photo(UUID())] {
        var recipe = EditRecipe()
        recipe.background = BackgroundEdit(choice: choice)
        #expect(!recipe.changesNothing)
        #expect(recipe.background.blurShare == nil, "Only Blur blurs")
        let loaded = try JSONDecoder().decode(
            EditRecipe.self, from: JSONEncoder().encode(recipe))
        #expect(loaded == recipe)
    }
}

@Test func everyColourHasItsOwnValue() {
    let colours = BackgroundColour.allCases.map(\.colour)
    for (index, colour) in colours.enumerated() {
        for other in colours[(index + 1)...] {
            #expect(colour != other)
        }
    }
}
