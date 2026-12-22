import EditCore
import Foundation
import Testing

// Every size and head position here is in docs/SPEC.md with its official source.

private let photo = PixelSize(width: 3_024, height: 4_032)

/// A made-up face: eyes at 40% and the chin at 48% of the photo's height, in the middle.
private let face = madeUpFace(
    box: Area(x: 0.44, y: 0.34, width: 0.12, height: 0.15), eyes: 0.4, chin: 0.48)

@Test(arguments: IDDocument.allCases)
func headEndsUpAtTheOfficialHeight(document: IDDocument) {
    let plan = IDPhotoPlanner(photo: photo).plan(for: document, face: face)

    let millimetresPerPixel = document.height / Double(plan.rect.height)
    let eyes = 0.4 * Double(photo.height)
    let chin = 0.48 * Double(photo.height)
    let headHeight = 2 * (chin - eyes) * millimetresPerPixel
    let eyesToChin = (chin - eyes) * millimetresPerPixel
    switch document {
    case .ukPassport:
        #expect(headHeight >= 29 && headHeight <= 34)
    case .schengenVisa:
        #expect(eyesToChin >= 13)
    case .usPassport:
        #expect(headHeight >= 25 && headHeight <= 35)
    }
    #expect(!plan.isTooClose)
}

@Test(arguments: IDDocument.allCases)
func faceIsInTheMiddleAndWholeInsideTheFrame(document: IDDocument) {
    let plan = IDPhotoPlanner(photo: photo).plan(for: document, face: face)

    let middle = Double(plan.rect.x) + Double(plan.rect.width) / 2
    #expect(abs(middle - 0.5 * Double(photo.width)) <= 1)
    let crown = 0.48 * Double(photo.height) - 2 * 0.08 * Double(photo.height)
    #expect(Double(plan.rect.y) < crown)
    #expect(Double(plan.rect.y + plan.rect.height) > 0.48 * Double(photo.height))
}

@Test func headTooLargeForThePhotoAsksToStepBack() {
    let close = madeUpFace(
        box: Area(x: 0.1, y: 0.1, width: 0.8, height: 0.8), eyes: 0.35, chin: 0.9)

    let plan = IDPhotoPlanner(photo: photo).plan(for: .ukPassport, face: close)

    #expect(plan.isTooClose)
    #expect(plan.rect.x >= 0 && plan.rect.x + plan.rect.width <= photo.width)
    #expect(plan.rect.y >= 0 && plan.rect.y + plan.rect.height <= photo.height)
}

@Test func savedSizeMatchesTheDocumentAtSixHundredPixelsPerInch() {
    #expect(IDDocument.ukPassport.pixelSize == PixelSize(width: 827, height: 1_063))
    #expect(IDDocument.usPassport.pixelSize == PixelSize(width: 1_200, height: 1_200))
}

@Test func idPhotoSwitchesRetouchingOff() {
    var recipe = EditRecipe()
    #expect(recipe.allowsRetouching)
    #expect(recipe.exactSize == nil)

    recipe.crop = CropEdit(
        choice: .idPhoto(.schengenVisa), area: Area(x: 0, y: 0, width: 0.5, height: 0.5))

    #expect(!recipe.allowsRetouching)
    #expect(recipe.exactSize == IDDocument.schengenVisa.pixelSize)
}

@Test func headOutlineLeavesRoomAboveAndBelow() {
    for document in IDDocument.allCases {
        let outline = document.headOutline

        #expect(outline.crown > 0 && outline.chin < 1 && outline.crown < outline.chin)
    }
}

/// A face with its box, pupils at the height `eyes` and the lowest outline point at `chin`.
private func madeUpFace(box: Area, eyes: Double, chin: Double) -> FaceFindings {
    var face = FaceFindings(box: box)
    let middle = box.x + box.width / 2
    face.leftPupil = [Position(x: middle - box.width / 4, y: eyes)]
    face.rightPupil = [Position(x: middle + box.width / 4, y: eyes)]
    face.faceContour = [
        Position(x: box.x, y: chin - 0.02), Position(x: middle, y: chin),
        Position(x: box.x + box.width, y: chin - 0.02),
    ]
    return face
}
