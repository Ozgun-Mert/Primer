import CoreGraphics
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

// "Resolution" from docs/ARCHITECTURE.md, section 4: a cropped photo keeps exactly the
// cropped pixels, never scaled, whichever way the camera stored them.

/// Neither centred nor the same on both sides, so a wrong turn or mirror shows.
private let keptArea = Area(x: 0.25, y: 0.1, width: 0.5, height: 0.6)

@Test(arguments: [
    CGImagePropertyOrientation.up, .upMirrored, .down, .downMirrored,
    .leftMirrored, .right, .rightMirrored, .left,
])
func croppedPhotoKeepsExactlyTheChosenPart(orientation: CGImagePropertyOrientation) async throws {
    let original = try encode(
        makeBlocks(width: 160, height: 120), as: "public.jpeg",
        details: [kCGImagePropertyOrientation: orientation.rawValue])
    let photo = try PhotoFile(data: original)
    let upright = PixelSize(width: photo.header.uprightWidth, height: photo.header.uprightHeight)
    let rect = keptArea.pixels(on: upright)

    let saved = try await Renderer().finishedFile(of: photo, with: cropRecipe())

    let savedHeader = try #require(PhotoHeader(of: saved))
    #expect(savedHeader.orientation == orientation)
    #expect(savedHeader.uprightWidth == rect.width)
    #expect(savedHeader.uprightHeight == rect.height)
    let wholeUpright = try #require(uprightPicture(of: original))
    let expected = try #require(
        wholeUpright.cropping(
            to: CGRect(x: rect.x, y: rect.y, width: rect.width, height: rect.height)))
    let savedUpright = try #require(uprightPicture(of: saved))
    let score = try similarity(expected, savedUpright)
    #expect(score >= 35, "The saved photo shows another part: PSNR \(score) dB")
}

@Test func previewShowsTheCroppedPart() async throws {
    let photo = try PhotoFile(data: makeJPEG(width: 400, height: 200, orientation: .up))

    let preview = try #require(
        await Renderer().preview(of: photo, with: cropRecipe(), longestSide: 400))

    #expect(preview.width == 200)
    #expect(preview.height == 120)
}

@Test func croppedPhotoKeepsAGainMapCutTheSameWay() async throws {
    let photo = try PhotoFile(data: makeHEICWithGainMap())
    let before = try #require(gainMapLayout(of: photo.originalData))
    // Shown in the test log, so a failure says what kind of gain map it was.
    print("Gain map of the test photo: \(before)")

    let file = try await Renderer().finishedFile(of: photo, with: cropRecipe())

    #expect(try PhotoFile(data: file).hasHDRGainMap)
    let after = try #require(gainMapLayout(of: file))
    let widthBefore = try #require(before["Width"] as? Int)
    #expect(after["Width"] as? Int == Int((Double(widthBefore) * keptArea.width).rounded()))
}

@Test func gainMapIsCutToTheSamePart() throws {
    let photo = try makeHEICWithGainMap()
    let source = try #require(CGImageSourceCreateWithData(photo as CFData, nil))
    let types = [kCGImageAuxiliaryDataTypeHDRGainMap, kCGImageAuxiliaryDataTypeISOGainMap]
    let info = try #require(
        types.lazy.compactMap { CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, $0) }.first)

    let cut = try #require(
        GainMapCrop.fitted(info, turn: 0, area: keptArea, scale: CGSize(width: 1, height: 1)))

    let layout =
        (cut as? [CFString: Any])?[kCGImageAuxiliaryDataInfoDataDescription] as? [String: Any]
    #expect(layout?["Width"] as? Int == 32)
    #expect(layout?["Height"] as? Int == 29)
}

@Test(arguments: [
    CGImagePropertyOrientation.up, .upMirrored, .down, .downMirrored,
    .leftMirrored, .right, .rightMirrored, .left,
])
func storedAreaOfTheWholePhotoIsTheWholePhoto(orientation: CGImagePropertyOrientation) {
    let whole = Area(x: 0, y: 0, width: 1, height: 1)

    #expect(StoredArea.of(whole, orientation: orientation) == whole)
}

private func cropRecipe() -> EditRecipe {
    var recipe = EditRecipe()
    recipe.crop = CropEdit(choice: .original, area: keptArea)
    return recipe
}

/// The size and pixel layout of a file's gain map, or nil if it has none.
private func gainMapLayout(of file: Data) -> [String: Any]? {
    guard let source = CGImageSourceCreateWithData(file as CFData, nil) else { return nil }
    let types = [kCGImageAuxiliaryDataTypeHDRGainMap, kCGImageAuxiliaryDataTypeISOGainMap]
    let info = types.lazy.compactMap { CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, $0) }
        .first
    let details = info as? [CFString: Any]
    return details?[kCGImageAuxiliaryDataInfoDataDescription] as? [String: Any]
}

private func uprightPicture(of file: Data) -> CGImage? {
    guard let source = CGImageSourceCreateWithData(file as CFData, nil) else { return nil }
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: 10_000,
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
}

@Test(arguments: [CGImagePropertyOrientation.up, .right])
func idPhotoHasTheDocumentsExactSize(orientation: CGImagePropertyOrientation) async throws {
    // Both photos are 900 × 1,200 pixels once upright.
    let sideways = orientation == .right
    let original = try makeJPEG(
        width: sideways ? 1_200 : 900, height: sideways ? 900 : 1_200, orientation: orientation)
    let photo = try PhotoFile(data: original)
    var recipe = EditRecipe()
    // 630 × 810 pixels: the 7 to 9 shape of a UK passport photo.
    let area = Area(x: 0.1, y: 0.1, width: 0.7, height: 0.675)
    recipe.crop = CropEdit(choice: .idPhoto(.ukPassport), area: area)

    let saved = try await Renderer().finishedFile(of: photo, with: recipe)

    let header = try #require(PhotoHeader(of: saved))
    #expect(header.uprightWidth == IDDocument.ukPassport.pixelSize.width)
    #expect(header.uprightHeight == IDDocument.ukPassport.pixelSize.height)
    let source = try #require(CGImageSourceCreateWithData(saved as CFData, nil))
    let details = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    #expect((details?[kCGImagePropertyDPIWidth] as? Double) == IDDocument.pixelsPerInch)
}

/// Twelve blocks of clearly different colours, 40 pixels each, so that the right part of the
/// photo survives compressing again, and a wrong part can't look similar.
private func makeBlocks(width: Int, height: Int) throws -> CGImage {
    guard let colours = CGColorSpace(name: CGColorSpace.displayP3),
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: colours, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { throw PictureNotMade() }
    let side = 40
    for column in 0..<(width / side) {
        for row in 0..<(height / side) {
            let shade = Double(column * 3 + row) / 12
            context.setFillColor(red: shade, green: 1 - shade, blue: Double(row) / 3, alpha: 1)
            context.fill(CGRect(x: column * side, y: row * side, width: side, height: side))
        }
    }
    guard let picture = context.makeImage() else { throw PictureNotMade() }
    return picture
}
