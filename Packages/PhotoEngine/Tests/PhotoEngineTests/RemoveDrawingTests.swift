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
    let object = Position(x: 0.45, y: 0.32)
    let photo = try PhotoFile(data: photoWithObject(at: object, orientation: orientation))
    let upright = PixelSize(width: photo.header.uprightWidth, height: photo.header.uprightHeight)
    let removal = RemovedArea(path: [Position(x: 0.43, y: 0.32), Position(x: 0.47, y: 0.32)])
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
    // The test picture's stored pixels are 320 wide, however the photo is turned.
    let width = 320
    var changed = 0
    for pixel in 0..<(plain.count / 4)
    where plain[pixel * 4..<pixel * 4 + 3] != removed[pixel * 4..<pixel * 4 + 3] {
        changed += 1
        let point = PixelPoint(x: Double(pixel % width) + 0.5, y: Double(pixel / width) + 0.5)
        #expect(gap.contains(point), "Pixel \(pixel) outside the gap changed")
    }
    #expect(changed > 0, "The gap is filled")
}

/// The test picture with a small magenta square at an upright position, so a removal there has
/// something to take away.
private func photoWithObject(at object: Position, orientation: CGImagePropertyOrientation)
    throws -> Data
{
    let plain = try makePicture(width: 320, height: 240)
    let colours = try #require(CGColorSpace(name: CGColorSpace.displayP3))
    let context = try #require(
        CGContext(
            data: nil, width: 320, height: 240, bitsPerComponent: 8, bytesPerRow: 0,
            space: colours, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
    context.draw(plain, in: CGRect(x: 0, y: 0, width: 320, height: 240))
    let uprightSize =
        orientation.isSideways
        ? PixelSize(width: 240, height: 320) : PixelSize(width: 320, height: 240)
    let stored = StoredPoint.of(
        object.pixels(on: uprightSize), upright: uprightSize, orientation: orientation)
    context.setFillColor(red: 1, green: 0, blue: 1, alpha: 1)
    // Core Graphics counts rows from the bottom.
    context.fill(CGRect(x: stored.x - 5, y: 240 - stored.y - 5, width: 10, height: 10))
    let picture = try #require(context.makeImage())
    return try encode(
        picture, as: "public.jpeg", details: [kCGImagePropertyOrientation: orientation.rawValue])
}

@Test func searchRegionStaysInsideThePicture() throws {
    let region = try #require(
        RemoveDrawing.region(
            around: PixelRect(x: -5, y: 10, width: 20, height: 20),
            on: PixelSize(width: 100, height: 40)))
    #expect(region.x == 0 && region.y == 0)
    #expect(region.x + region.width <= 100 && region.y + region.height <= 40)
}
