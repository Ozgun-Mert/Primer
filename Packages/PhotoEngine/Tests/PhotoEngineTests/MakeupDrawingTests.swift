import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

private func recipe(with choices: [MakeupChoice]) -> EditRecipe {
    var recipe = EditRecipe()
    for choice in choices {
        if let part = choice.shade?.part { recipe.makeup[TestPicture.madeUpFace][part] = choice }
    }
    return recipe
}

/// Whether the stored pixel at `column`, `row` can get makeup from any of the parts.
private func canChange(
    column: Int, row: Int, parts: [MakeupPart], photo: PhotoFile
) -> Bool {
    let upright = PixelSize(width: photo.header.uprightWidth, height: photo.header.uprightHeight)
    let areas = MakeupAreas(face: TestPicture.madeUpFace, photo: upright)
    return parts.contains { part in
        let outlines = (try? areas.outlines(for: part).get()) ?? []
        return outlines.contains { outline in
            let stored = MakeupDrawing.stored(
                outline, upright: upright, orientation: photo.header.orientation)
            return stored.coverage(x: column, y: row) > 0
        }
    }
}

// The "untouched areas" check from docs/ARCHITECTURE.md, section 4.
@Test(arguments: [CGImagePropertyOrientation.up, .right, .leftMirrored])
func lipstickAndBlushLeaveEveryOtherPixelUnchanged(
    orientation: CGImagePropertyOrientation
) async throws {
    let photo = try facePhoto(orientation: orientation)
    let choices = [MakeupChoice(shadeID: "lips.red"), MakeupChoice(shadeID: "cheeks.peach")]
    let renderer = Renderer()

    let plain = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: EditRecipe()))
    let madeUp = try await rgbaBytes(
        of: renderer.fullSizePicture(of: photo, with: recipe(with: choices)))

    let width = orientation.isSideways ? 400 : 300
    var changed = 0
    for pixel in 0..<(plain.count / 4) {
        let same = plain[pixel * 4..<pixel * 4 + 3] == madeUp[pixel * 4..<pixel * 4 + 3]
        if !same { changed += 1 }
        guard !same else { continue }
        let (column, row) = (pixel % width, pixel / width)
        #expect(
            canChange(column: column, row: row, parts: [.lips, .cheeks], photo: photo),
            "Pixel \(column), \(row) changed outside the makeup")
    }
    #expect(changed > 100, "The lipstick and blush show")
}

@Test func lipstickLeavesTheTeethClean() async throws {
    let photo = try facePhoto(orientation: .up)
    let renderer = Renderer()

    let plain = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: EditRecipe()))
    let madeUp = try await rgbaBytes(
        of: renderer.fullSizePicture(
            of: photo, with: recipe(with: [MakeupChoice(shadeID: "lips.red", strength: 1)])))

    let teethPixel = (220 * 300 + 150) * 4
    let lipPixel = (214 * 300 + 150) * 4
    #expect(plain[teethPixel..<teethPixel + 3] == madeUp[teethPixel..<teethPixel + 3])
    #expect(plain[lipPixel..<lipPixel + 3] != madeUp[lipPixel..<lipPixel + 3])
}

@Test func eyeMakeupLeavesEveryOtherPixelUnchanged() async throws {
    let photo = try facePhoto(orientation: .right)
    let choices = [
        MakeupChoice(shadeID: "eyelids.plum"), MakeupChoice(shadeID: "eyeliner.black"),
        MakeupChoice(shadeID: "eyebrows.darkBrown"),
    ]
    let renderer = Renderer()

    let plain = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: EditRecipe()))
    let madeUp = try await rgbaBytes(
        of: renderer.fullSizePicture(of: photo, with: recipe(with: choices)))

    var changed = 0
    for pixel in 0..<(plain.count / 4)
    where plain[pixel * 4..<pixel * 4 + 3] != madeUp[pixel * 4..<pixel * 4 + 3] {
        changed += 1
        let (column, row) = (pixel % 400, pixel / 400)
        #expect(
            canChange(
                column: column, row: row, parts: [.eyelids, .eyeliner, .eyebrows], photo: photo),
            "Pixel \(column), \(row) changed outside the makeup")
    }
    #expect(changed > 30, "The eye makeup shows")
}

// docs/ARCHITECTURE.md, section 7: PhotoEngine must give the same results as EditCore.
@Test func drawingGivesTheSameColoursAsEditCore() throws {
    let photo = try facePhoto(orientation: .up)
    let upright = PixelSize(width: 300, height: 400)
    let outline = try #require(
        try MakeupAreas(face: TestPicture.madeUpFace, photo: upright).outlines(for: .lips).get()
            .first)
    let area = try #require(outline.pixelBounds(on: upright))
    let colours = try #require(CGColorSpace(name: CGColorSpace.extendedLinearSRGB))
    let context = CIContext(options: [.workingFormat: CIFormat.RGBAf, .workingColorSpace: colours])
    let original = try #require(CIImage(data: photo.originalData))
    let choice = MakeupChoice(shadeID: "lips.berry", strength: 0.8)

    let drawn = MakeupDrawing(context: context).painting(original, inside: outline, with: choice)

    let bounds = CGRect(
        x: area.x, y: 400 - area.y - area.height, width: area.width, height: area.height)
    let before = render(original, in: bounds, context, colours)
    let after = render(drawn, in: bounds, context, colours)
    let patch = MakeupPatch(area: area, pixels: before)
    let expected = try MakeupPainter.painting(patch, inside: outline, with: choice).get().patch
    let largest = zip(after, expected.pixels).map { abs($0 - $1) }.max() ?? 1
    #expect(largest < 0.002)
    #expect(after != before)
}

private func render(
    _ picture: CIImage, in bounds: CGRect, _ context: CIContext, _ colours: CGColorSpace
) -> [Float] {
    var pixels = [Float](repeating: 0, count: Int(bounds.width * bounds.height) * 4)
    pixels.withUnsafeMutableBytes { memory in
        guard let start = memory.baseAddress else { return }
        context.render(
            picture, toBitmap: start, rowBytes: Int(bounds.width) * 16, bounds: bounds,
            format: .RGBAf, colorSpace: colours)
    }
    return pixels
}
