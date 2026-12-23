import CoreGraphics
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

/// The spot on the left cheek of the computer-made face.
private let spot = Position(x: 0.43, y: 0.47)

@Test(arguments: [CGImagePropertyOrientation.up, .right, .downMirrored])
func removedSpotLeavesPixelsFurtherAwayUnchanged(
    orientation: CGImagePropertyOrientation
) async throws {
    let photo = try facePhoto(orientation: orientation, spot: spot)
    let upright = PixelSize(width: 300, height: 400)
    let fix = SpotFix.tapped(at: spot, faces: [TestPicture.madeUpFace], photo: upright)
    var recipe = EditRecipe()
    recipe.retouch.spots = [fix]
    let renderer = Renderer()

    let plain = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: EditRecipe()))
    let fixed = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: recipe))

    let (centre, radius) = fix.pixels(on: upright)
    let storedCentre = StoredPoint.of(centre, upright: upright, orientation: orientation)
    let width = orientation.isSideways ? 400 : 300
    var changed = 0
    for pixel in 0..<(plain.count / 4)
    where plain[pixel * 4..<pixel * 4 + 3] != fixed[pixel * 4..<pixel * 4 + 3] {
        changed += 1
        let point = PixelPoint(x: Double(pixel % width) + 0.5, y: Double(pixel / width) + 0.5)
        #expect(point.distance(to: storedCentre) <= radius * SpotRemover.blendShare + 0.75)
    }
    #expect(changed > 0, "The spot is covered")
    let middle = (Int(storedCentre.y) * width + Int(storedCentre.x)) * 4
    let nearbySkin = (Int(storedCentre.y) * width + Int(storedCentre.x) + 8) * 4
    #expect(abs(Int(plain[middle]) - Int(plain[nearbySkin])) > 30, "The spot shows before")
    #expect(abs(Int(fixed[middle]) - Int(plain[nearbySkin])) < 10, "The spot looks like the skin")
}

@Test func evenSkinAndDarkCirclesStayOnTheSkin() async throws {
    let photo = try facePhoto(orientation: .right)
    let upright = PixelSize(width: 300, height: 400)
    var retouch = FaceRetouch(face: TestPicture.madeUpFace)
    retouch.evenSkin = 1
    retouch.darkCircles = 1
    var recipe = EditRecipe()
    recipe.retouch[TestPicture.madeUpFace] = retouch
    let renderer = Renderer()

    let plain = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: EditRecipe()))
    let retouched = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: recipe))

    let areas = SkinAreas(face: TestPicture.madeUpFace, photo: upright)
    let outlines = ([areas.skin].compactMap { $0 } + areas.underEyes.map { $0.under }).map {
        MakeupDrawing.stored($0, upright: upright, orientation: .right)
    }
    for pixel in 0..<(plain.count / 4)
    where plain[pixel * 4..<pixel * 4 + 3] != retouched[pixel * 4..<pixel * 4 + 3] {
        let (column, row) = (pixel % 400, pixel / 400)
        #expect(
            outlines.contains { $0.coverage(x: column, y: row) > 0 },
            "Pixel \(column), \(row) changed off the skin")
    }
}

@Test func whiterTeethLeaveTheLipsAndSkinUnchanged() async throws {
    let photo = try facePhoto(orientation: .up)
    let upright = PixelSize(width: 300, height: 400)
    var retouch = FaceRetouch(face: TestPicture.madeUpFace)
    retouch.whitenTeeth = 1
    retouch.brightenEyes = 1
    retouch.fixRedEyes = true
    var recipe = EditRecipe()
    recipe.retouch[TestPicture.madeUpFace] = retouch
    let renderer = Renderer()

    let plain = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: EditRecipe()))
    let retouched = try await rgbaBytes(of: renderer.fullSizePicture(of: photo, with: recipe))

    let areas = SkinAreas(face: TestPicture.madeUpFace, photo: upright)
    let outlines = [areas.mouthOpening].compactMap { $0 } + areas.eyes
    for pixel in 0..<(plain.count / 4)
    where plain[pixel * 4..<pixel * 4 + 3] != retouched[pixel * 4..<pixel * 4 + 3] {
        let (column, row) = (pixel % 300, pixel / 300)
        #expect(
            outlines.contains { $0.coverage(x: column, y: row) > 0 },
            "Pixel \(column), \(row) changed outside the teeth and eyes")
    }
    let teeth = (220 * 300 + 150) * 4
    #expect(retouched[teeth + 2] > plain[teeth + 2], "The teeth get less yellow")
}
