import CoreGraphics
import CoreImage
import EditCore
import Foundation
import Testing

@testable import PhotoEngine

// Each slider's direction, checked on a computer-made grey picture.

private let grey = CIImage(color: CIColor(red: 0.2, green: 0.2, blue: 0.2))
    .cropped(to: CGRect(x: 0, y: 0, width: 8, height: 8))

@Test func brighterSliderMakesThePictureLighter() throws {
    let before = try average(of: grey)
    let lighter = try average(of: LightDrawing.applying(slider(brightness: 0.5), to: grey))

    #expect(lighter.green > before.green * 1.3)
}

@Test func warmerSliderAddsRedAndTakesBlue() throws {
    let warm = try average(of: LightDrawing.applying(slider(warmth: 1), to: grey))

    #expect(warm.red > warm.blue)
}

@Test func moreContrastMovesDarkTonesFurtherDown() throws {
    let before = try average(of: grey)
    let stronger = try average(of: LightDrawing.applying(slider(contrast: 1), to: grey))

    #expect(stronger.green < before.green)
}

@Test func slidersInTheMiddleReturnThePictureUnchanged() {
    #expect(LightDrawing.applying(LightEdit(), to: grey) === grey)
}

@Test func filterWithoutStrengthReturnsThePictureUnchanged() {
    let filter = FilterEdit(look: .blackAndWhite, strength: 0)

    #expect(LightDrawing.applying(filter, to: grey) === grey)
}

@Test(arguments: FilterLook.allCases)
func everyFilterChangesThePicture(look: FilterLook) throws {
    let colourful = CIImage(color: CIColor(red: 0.6, green: 0.3, blue: 0.2))
        .cropped(to: CGRect(x: 0, y: 0, width: 8, height: 8))

    let before = try average(of: colourful)
    let after = try average(
        of: LightDrawing.applying(FilterEdit(look: look, strength: 1), to: colourful))

    let difference =
        abs(after.red - before.red) + abs(after.green - before.green)
        + abs(after.blue - before.blue)
    #expect(difference > 0.01)
}

@Test func turnedPictureKeepsItsSize() {
    let picture = CIImage(color: .red).cropped(to: CGRect(x: 0, y: 0, width: 400, height: 300))

    let turned = TurnDrawing.turning(picture, by: 0.05)

    #expect(turned.extent == picture.extent)
}

@Test func turnedGainMapKeepsItsSize() throws {
    let width = 20
    let height = 10
    let bytes = Data((0..<(width * height)).map { UInt8($0 % 256) })
    let map = GainMapPixels(
        bytes: bytes, width: width, height: height, bytesPerRow: width, bytesPerPixel: 1)

    let turned = map.turned(by: 0.05)

    #expect(turned.width == width && turned.height == height)
    #expect(turned.bytes.count == turned.bytesPerRow * height)
}

@Test func savedPhotoWithLightChangesIsWrittenAgain() async throws {
    let picture = try makePicture(width: 64, height: 48)
    let photo = try PhotoFile(data: encode(picture, as: "public.jpeg"))
    var recipe = EditRecipe()
    recipe.light.brightness = 0.3

    let saved = try await Renderer().finishedFile(of: photo, with: recipe)

    #expect(saved != photo.originalData)
}

@Test func autoFindsSomethingToDoOnADarkPhoto() throws {
    let dark = CIImage(color: CIColor(red: 0.02, green: 0.02, blue: 0.02))
        .cropped(to: CGRect(x: 0, y: 0, width: 64, height: 48))
    guard let colours = CGColorSpace(name: CGColorSpace.sRGB),
        let picture = CIContext().createCGImage(
            dark, from: dark.extent, format: .RGBA8, colorSpace: colours)
    else { throw PictureNotMade() }
    let photo = try PhotoFile(data: encode(picture, as: "public.jpeg"))

    let auto = AutoAnalysis.edit(for: photo)

    #expect(auto.light.brightness > 0)
}

private func slider(brightness: Double = 0, contrast: Double = 0, warmth: Double = 0) -> LightEdit {
    LightEdit(brightness: brightness, contrast: contrast, warmth: warmth, colour: 0)
}

/// The average linear red, green and blue of a picture.
private func average(of picture: CIImage) throws -> (red: Double, green: Double, blue: Double) {
    guard let linear = CGColorSpace(name: CGColorSpace.linearSRGB) else { throw PictureNotMade() }
    let context = CIContext(options: [.workingColorSpace: linear])
    var pixel = [Float](repeating: 0, count: 4)
    let averaged = picture.applyingFilter(
        "CIAreaAverage", parameters: [kCIInputExtentKey: CIVector(cgRect: picture.extent)])
    context.render(
        averaged, toBitmap: &pixel, rowBytes: 16, bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
        format: .RGBAf, colorSpace: linear)
    return (Double(pixel[0]), Double(pixel[1]), Double(pixel[2]))
}
