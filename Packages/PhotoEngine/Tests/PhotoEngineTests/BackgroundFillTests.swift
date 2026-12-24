import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

/// Task 7.4: Fill background adds a soft copy of the background beyond the photo's edge and
/// leaves the photo's own pixels as they were.
struct BackgroundFillTests {
    /// A crop that reaches a fifth of the photo's width past its left edge.
    static let reachingLeft = Area(x: -0.2, y: 0, width: 0.8, height: 1)

    static func fillRecipe() -> EditRecipe {
        var recipe = EditRecipe()
        recipe.crop = CropEdit(choice: .post, area: reachingLeft, fillsBackground: true)
        return recipe
    }

    @Test(arguments: [CGImagePropertyOrientation.up, .right])
    func photoKeepsItsPixelsAndGetsWider(orientation: CGImagePropertyOrientation) async throws {
        let photo = try PhotoFile(data: makeJPEG(width: 320, height: 240, orientation: orientation))
        let renderer = Renderer(foregroundFinder: ForegroundFinder { _ in nil })
        let plain = try await renderer.fullSizePicture(of: photo, with: EditRecipe())
        let filled = try await renderer.fullSizePicture(of: photo, with: Self.fillRecipe())

        let upright = PixelSize(
            width: photo.header.uprightWidth, height: photo.header.uprightHeight)
        let kept = Self.reachingLeft.pixels(on: upright)
        let size = orientation.isSideways ? (kept.height, kept.width) : (kept.width, kept.height)
        #expect(filled.width == size.0 && filled.height == size.1)

        // The photo's own part, in the camera's stored pixels, is the same as before.
        let stored = StoredArea.of(Self.reachingLeft, orientation: orientation)
            .pixels(on: PixelSize(width: plain.width, height: plain.height))
        let before = try rgbaBytes(of: plain)
        let after = try rgbaBytes(of: filled)
        for row in stride(
            from: max(stored.y, 0), to: min(stored.y + stored.height, plain.height), by: 7)
        {
            for column in stride(
                from: max(stored.x, 0), to: min(stored.x + stored.width, plain.width), by: 5)
            {
                let old = (row * plain.width + column) * 4
                let new = ((row - stored.y) * filled.width + column - stored.x) * 4
                #expect(before[old..<(old + 3)] == after[new..<(new + 3)])
            }
        }
    }

    @Test func addedBackgroundContinuesTheEdge() throws {
        let picture = CIImage(cgImage: try makePicture(width: 200, height: 100))
        let extended = BackgroundFill.extended(picture, mask: nil)
        #expect(extended.extent == picture.extent.insetBy(dx: -200, dy: -100))
        let colours = try #require(CGColorSpace(name: CGColorSpace.displayP3))
        let strip = try #require(
            CIContext().createCGImage(
                extended, from: CGRect(x: -2, y: 80, width: 4, height: 1), format: .RGBA8,
                colorSpace: colours))
        let bytes = try rgbaBytes(of: strip)
        // Next to the edge, the mirrored copy is still sharp, so it matches the edge pixel.
        for channel in 0..<3 {
            #expect(abs(Int(bytes[4 + channel]) - Int(bytes[8 + channel])) <= 8)
        }
    }
}
