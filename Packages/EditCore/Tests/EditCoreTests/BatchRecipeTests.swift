import EditCore
import Foundation
import Testing

/// Task 9.1: one edit passes its look, light, filter, crop shape and background to other
/// photos, while spots and removed objects stay where they were made.
struct BatchRecipeTests {
    static let photo = PixelSize(width: 4_000, height: 3_000)

    static func face(middleX: Double) -> FaceFindings {
        FaceFindings(box: Area(x: middleX - 0.05, y: 0.3, width: 0.1, height: 0.13))
    }

    static func edited() -> EditRecipe {
        var recipe = EditRecipe()
        recipe.auto = AutoEdit(light: LightEdit(), turn: 0.02)
        recipe.light.warmth = 0.3
        recipe.filter = FilterEdit(look: .warm)
        recipe.crop = CropEdit(choice: .story, area: Area(x: 0.3, y: 0, width: 0.3, height: 1))
        recipe.background = BackgroundEdit(choice: .blur)
        recipe.removals = [RemovedArea(path: [Position(x: 0.1, y: 0.1)])]
        recipe.retouch.spots = [
            SpotFix.tapped(at: Position(x: 0.5, y: 0.4), faces: [], photo: photo)
        ]
        var makeup = FaceMakeup(face: face(middleX: 0.45))
        makeup.apply(MakeupLooks.all.first, strength: 0.7)
        recipe.makeup[face(middleX: 0.45)] = makeup
        return recipe
    }

    @Test func passesOnWhatSuitsEveryPhoto() {
        let batch = BatchRecipe(from: Self.edited())
        let other = PhotoFindings(faces: [Self.face(middleX: 0.7)])
        let measured = AutoEdit(light: LightEdit(), turn: -0.01)

        let recipe = batch.recipe(for: other, photo: Self.photo, auto: measured)

        #expect(recipe.auto == measured, "Auto measures every photo on its own")
        #expect(recipe.light.warmth == 0.3)
        #expect(recipe.filter == FilterEdit(look: .warm))
        #expect(recipe.background.choice == .blur)
        #expect(recipe.removals.isEmpty, "Removed objects stay on their photo")
        #expect(recipe.retouch.spots.isEmpty, "Spots stay on their photo")
        #expect(recipe.crop.choice == .story)
        let middle = (recipe.crop.area.map { $0.x + $0.width / 2 }) ?? 0
        #expect(abs(middle - 0.7) < 0.02, "The crop is found again around this photo's person")
        let look = recipe.makeup[Self.face(middleX: 0.7)].look
        #expect(look?.lookID == MakeupLooks.all.first?.id)
        #expect(look?.strength == 0.7)
    }

    @Test func photoWithoutFacesGetsNoMakeup() {
        let batch = BatchRecipe(from: Self.edited())
        let recipe = batch.recipe(for: PhotoFindings(), photo: Self.photo, auto: nil)
        #expect(!recipe.makeup.isVisible)
        #expect(recipe.auto == nil, "Without a measurement, Auto stays off")
    }

    @Test func untouchedEditPassesOnNothing() {
        let batch = BatchRecipe(from: EditRecipe())
        let recipe = batch.recipe(
            for: PhotoFindings(faces: [Self.face(middleX: 0.5)]), photo: Self.photo, auto: nil)
        #expect(recipe.changesNothing)
    }
}
