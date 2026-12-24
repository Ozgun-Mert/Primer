import CoreGraphics
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

/// Task 8.2 on the Mac: a removal changes only the pixels of its gap, also when the camera
/// stored the photo turned.
@Test(arguments: [CGImagePropertyOrientation.up, .right, .downMirrored])
func removalLeavesPixelsOutsideTheGapUnchanged(orientation: CGImagePropertyOrientation)
    async throws
{
    let photo = try PhotoFile(data: makeJPEG(width: 320, height: 240, orientation: orientation))
    let upright = PixelSize(width: photo.header.uprightWidth, height: photo.header.uprightHeight)
    let removal = RemovedArea(path: [Position(x: 0.4, y: 0.3), Position(x: 0.5, y: 0.35)])
    var recipe = EditRecipe()
    recipe.removals = [removal]
    let renderer = Renderer()

    let plain = try rgbaBytes(of: await renderer.fullSizePicture(of: photo, with: EditRecipe()))
    let removed = try rgbaBytes(of: await renderer.fullSizePicture(of: photo, with: recipe))

    let uprightGap = removal.gap(on: upright)
    let gap = GapShape(
        points: uprightGap.points.map {
            StoredPoint.of($0, upright: upright, orientation: orientation)
        },
        radius: uprightGap.radius)
    let width = orientation.isSideways ? 240 : 320
    var changed = 0
    for pixel in 0..<(plain.count / 4)
    where plain[pixel * 4..<pixel * 4 + 3] != removed[pixel * 4..<pixel * 4 + 3] {
        changed += 1
        let point = PixelPoint(x: Double(pixel % width) + 0.5, y: Double(pixel / width) + 0.5)
        #expect(gap.contains(point), "Pixel \(pixel) outside the gap changed")
    }
    #expect(changed > 0, "The gap is filled")
}

@Test func searchRegionStaysInsideThePicture() throws {
    let region = try #require(
        RemoveDrawing.region(
            around: PixelRect(x: -5, y: 10, width: 20, height: 20),
            on: PixelSize(width: 100, height: 40)))
    #expect(region.x == 0 && region.y == 0)
    #expect(region.x + region.width <= 100 && region.y + region.height <= 40)
}
