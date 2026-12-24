import EditCore
import Foundation
import Testing

/// Task 9.3: an edit stored in Apple's Photos app can be continued later.
@Test func editStoredInPhotosCanBeContinued() throws {
    var recipe = EditRecipe()
    recipe.light.brightness = 0.2
    recipe.filter = FilterEdit(look: .retro)
    recipe.background = BackgroundEdit(choice: .colour(.cream))

    let stored = try PhotosAdjustment.data(of: recipe)

    #expect(PhotosAdjustment.recipe(from: stored) == recipe)
    #expect(
        PhotosAdjustment.canContinue(
            formatIdentifier: PhotosAdjustment.formatIdentifier,
            formatVersion: PhotosAdjustment.formatVersion))
}

@Test func otherAppsEditsAreNotContinued() {
    #expect(
        !PhotosAdjustment.canContinue(formatIdentifier: "com.example.other", formatVersion: "1"))
    #expect(
        !PhotosAdjustment.canContinue(
            formatIdentifier: PhotosAdjustment.formatIdentifier, formatVersion: "2"))
    #expect(PhotosAdjustment.recipe(from: Data("broken".utf8)) == nil)
}
