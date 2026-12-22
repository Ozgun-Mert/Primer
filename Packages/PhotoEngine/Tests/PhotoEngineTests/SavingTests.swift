import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

// The checks from docs/ARCHITECTURE.md, section 4. "Untouched areas" comes with the first
// tool that changes only one area, lipstick in task 5.3.

@Test(arguments: PhotoFormat.allCases)
func unchangedPhotoIsSavedByteForByte(format: PhotoFormat) async throws {
    let photo = try testPhoto(format, width: 64, height: 48)

    let saved = try await Renderer().finishedFile(of: photo, with: EditRecipe())

    #expect(saved == photo.originalData)
}

@Test(arguments: PhotoFormat.allCases)
func savedPhotoKeepsSizeFormatAndColours(format: PhotoFormat) async throws {
    let photo = try testPhoto(format, width: 96, height: 64)

    let file = try await Renderer().finishedFile(of: photo, with: changedRecipe())
    let saved = try PhotoFile(data: file)

    #expect(saved.format == format)
    #expect(saved.header == photo.header)
    #expect(saved.bitDepth == photo.bitDepth)
    #expect(colourProfile(of: saved) == colourProfile(of: photo))
}

@Test func sixteenBitPNGStaysSixteenBit() async throws {
    let picture = try makePicture(width: 32, height: 32, bitsPerComponent: 16)
    let photo = try PhotoFile(data: encode(picture, as: PhotoFormat.png.typeIdentifier))

    let file = try await Renderer().finishedFile(of: photo, with: changedRecipe())
    let saved = try PhotoFile(data: file)

    #expect(saved.bitDepth == 16)
}

@Test func savedPhotoKeepsDatePlaceCameraAndOrientation() async throws {
    let details: [CFString: Any] = [
        kCGImagePropertyOrientation: CGImagePropertyOrientation.right.rawValue,
        kCGImagePropertyExifDictionary: [
            kCGImagePropertyExifDateTimeOriginal: "2026:07:14 18:30:05"
        ],
        kCGImagePropertyGPSDictionary: [
            kCGImagePropertyGPSLatitude: 48.137, kCGImagePropertyGPSLatitudeRef: "N",
            kCGImagePropertyGPSLongitude: 11.575, kCGImagePropertyGPSLongitudeRef: "E",
        ],
        kCGImagePropertyTIFFDictionary: [
            kCGImagePropertyTIFFMake: "Test maker", kCGImagePropertyTIFFModel: "Test camera",
        ],
    ]
    let picture = try makePicture(width: 64, height: 48)
    let original = try encode(picture, as: "public.jpeg", details: details)
    let photo = try PhotoFile(data: original)

    let saved = try await Renderer().finishedFile(of: photo, with: changedRecipe())

    let before = try photoDetails(of: original)
    let after = try photoDetails(of: saved)
    #expect(after.orientation == before.orientation)
    #expect(after.date == "2026:07:14 18:30:05")
    #expect(after.date == before.date)
    #expect(after.latitude == before.latitude && after.longitude == before.longitude)
    #expect(after.camera == before.camera)
}

@Test(arguments: [PhotoFormat.heic, .jpeg, .png])
func savedPhotoLooksLikeTheDrawnPicture(format: PhotoFormat) async throws {
    let photo = try testPhoto(format, width: 256, height: 192)
    let renderer = Renderer()

    let drawn = try await renderer.fullSizePicture(of: photo, with: changedRecipe())
    let saved = try await renderer.finishedFile(of: photo, with: changedRecipe())

    let savedPicture = try #require(firstPicture(in: saved))
    #expect(try similarity(drawn, savedPicture) >= 45)
}

@Test func savedPhotoKeepsItsHDRGainMap() async throws {
    let original = try makeHEICWithGainMap()
    let photo = try PhotoFile(data: original)
    try #require(photo.hasHDRGainMap)

    let file = try await Renderer().finishedFile(of: photo, with: changedRecipe())
    let saved = try PhotoFile(data: file)

    #expect(saved.hasHDRGainMap)
}

private func testPhoto(_ format: PhotoFormat, width: Int, height: Int) throws -> PhotoFile {
    let picture = try makePicture(width: width, height: height)
    return try PhotoFile(data: encode(picture, as: format.typeIdentifier))
}

/// A recipe that is not empty, so the photo is drawn and written again.
private func changedRecipe() -> EditRecipe {
    var recipe = EditRecipe()
    recipe.light.brightness = 0.2
    return recipe
}

private func colourProfile(of photo: PhotoFile) -> String? {
    let source = CGImageSourceCreateWithData(photo.originalData as CFData, nil)
    let properties = source.flatMap { CGImageSourceCopyPropertiesAtIndex($0, 0, nil) }
    return (properties as? [CFString: Any])?[kCGImagePropertyProfileName] as? String
}

private func firstPicture(in file: Data) -> CGImage? {
    CGImageSourceCreateWithData(file as CFData, nil).flatMap {
        CGImageSourceCreateImageAtIndex($0, 0, nil)
    }
}
