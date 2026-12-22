import EditCore
import Foundation
import Testing

@Test func printIsTurnedLikeThePhoto() {
    let landscape = PixelSize(width: 4_032, height: 3_024)
    let portrait = PixelSize(width: 3_024, height: 4_032)

    #expect(PrintSize.tenByFifteen.shape(for: landscape) == CropShape(width: 3, height: 2))
    #expect(PrintSize.tenByFifteen.shape(for: portrait) == CropShape(width: 2, height: 3))
    #expect(PrintSize.a4.shape(for: portrait) == CropShape(width: 210, height: 297))
}

@Test func printBelowTwoHundredPixelsPerInchLooksBlurry() {
    // 15 cm are 5.9 inches, so 1,181 pixels give exactly 200 pixels per inch.
    let sharp = PixelRect(x: 0, y: 0, width: 1_182, height: 788)
    let blurry = PixelRect(x: 0, y: 0, width: 1_180, height: 787)

    #expect(!PrintSize.tenByFifteen.looksBlurry(from: sharp))
    #expect(PrintSize.tenByFifteen.looksBlurry(from: blurry))
}

@Test func largerPrintsNeedMorePixels() {
    let crop = PixelRect(x: 0, y: 0, width: 2_000, height: 1_333)

    #expect(!PrintSize.tenByFifteen.looksBlurry(from: crop))
    #expect(PrintSize.twentyByThirty.looksBlurry(from: crop))
}

@Test func wallpaperHasTheScreensExactShape() {
    let screen = PixelSize(width: 1_179, height: 2_556)
    let photo = PixelSize(width: 3_024, height: 4_032)

    let shape = CropChoice.wallpaper(screen: screen).shape(for: photo)

    #expect(shape.widthPerHeight == 1_179.0 / 2_556.0)
}

@Test func printAndWallpaperCropsSurviveSavingAndLoading() throws {
    for choice in CropChoice.prints + [.wallpaper(screen: PixelSize(width: 1_179, height: 2_556))] {
        var recipe = EditRecipe()
        recipe.crop = CropEdit(choice: choice, area: Area(x: 0, y: 0, width: 0.5, height: 1))

        let saved = try JSONEncoder().encode(recipe)

        #expect(try JSONDecoder().decode(EditRecipe.self, from: saved) == recipe)
    }
}
