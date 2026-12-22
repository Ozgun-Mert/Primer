import CoreGraphics
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

// "Resolution" from docs/ARCHITECTURE.md, section 4: a cropped photo keeps exactly the
// cropped pixels, never scaled, whichever way the camera stored them.

private let keptArea = Area(x: 0.25, y: 0.1, width: 0.5, height: 0.6)

@Test(arguments: [
    CGImagePropertyOrientation.up, .upMirrored, .down, .downMirrored,
    .leftMirrored, .right, .rightMirrored, .left,
])
func croppedPhotoKeepsExactlyTheChosenPart(orientation: CGImagePropertyOrientation) async throws {
    let original = try makeJPEG(width: 160, height: 120, orientation: orientation)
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
    #expect(try similarity(expected, savedUpright) >= 35)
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

    let file = try await Renderer().finishedFile(of: photo, with: cropRecipe())
    let saved = try PhotoFile(data: file)

    #expect(saved.hasHDRGainMap)
    let source = try #require(CGImageSourceCreateWithData(file as CFData, nil))
    let gainMap = [kCGImageAuxiliaryDataTypeHDRGainMap, kCGImageAuxiliaryDataTypeISOGainMap]
        .lazy.compactMap { CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, $0) }.first
    let layout = try #require(
        (gainMap as? [CFString: Any])?[kCGImageAuxiliaryDataInfoDataDescription] as? [String: Any])
    let original = try #require(
        CGImageSourceCreateWithData(photo.originalData as CFData, nil).flatMap {
            CGImageSourceCopyAuxiliaryDataInfoAtIndex($0, 0, kCGImageAuxiliaryDataTypeHDRGainMap)
                ?? CGImageSourceCopyAuxiliaryDataInfoAtIndex(
                    $0, 0, kCGImageAuxiliaryDataTypeISOGainMap)
        })
    let originalLayout = try #require(
        (original as? [CFString: Any])?[kCGImageAuxiliaryDataInfoDataDescription] as? [String: Any])
    let originalWidth = try #require(originalLayout["Width"] as? Int)
    #expect(layout["Width"] as? Int == Int((Double(originalWidth) * keptArea.width).rounded()))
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
