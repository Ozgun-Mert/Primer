import EditCore
import Foundation
import Testing

// The test cases from docs/ARCHITECTURE.md, section 6. Faces are made up, never real people.

private let landscape = PixelSize(width: 4_000, height: 3_000)
private let portrait = PixelSize(width: 3_000, height: 4_000)
private let story = CropShape(width: 9, height: 16)
private let post = CropShape(width: 4, height: 5)

@Test func onePersonInTheMiddleIsCentredInTheLargestCrop() {
    let findings = PhotoFindings(faces: [face(middleX: 0.5, top: 0.3, height: 0.12)])

    let plan = CropPlanner(photo: landscape, findings: findings).plan(for: story)

    #expect(plan.rect.width == 1_688 || plan.rect.width == 1_687)
    // 9:16 can be met exactly only to the nearest pixel, so one row may be left out.
    #expect(plan.rect.height >= 2_999)
    #expect(offCentre(0.5, in: plan.rect, on: landscape) <= 0.02)
    #expect(plan.fillBackgroundSide == nil)
}

@Test func personLeftOfTheMiddleIsCentredInASmallerCrop() {
    let findings = PhotoFindings(faces: [face(middleX: 0.4, top: 0.3, height: 0.1)])
    let planner = CropPlanner(photo: portrait, findings: findings)

    let plan = planner.plan(for: post)

    #expect(plan.rect.width < 3_000)
    #expect(Double(plan.rect.width) >= 3_000 * 0.75)
    #expect(offCentre(0.4, in: plan.rect, on: portrait) <= 0.02)
    #expect(plan.fillBackgroundSide == nil)
}

@Test(arguments: [(0.06, CropSide.left), (0.94, CropSide.right)])
func personAtTheEdgeStaysWholeAndGetsFillBackground(middleX: Double, side: CropSide) {
    let person = face(middleX: middleX, top: 0.3, height: 0.08)
    let findings = PhotoFindings(faces: [person])

    let plan = CropPlanner(photo: portrait, findings: findings).plan(for: post)

    #expect(holds(person.box, plan.rect, on: portrait))
    #expect(plan.fillBackgroundSide == side)
}

@Test(arguments: [(0.06, CropSide.left), (0.94, CropSide.right)])
func fillBackgroundPutsThePersonAtTheEdgeInTheMiddle(middleX: Double, side: CropSide) throws {
    let person = face(middleX: middleX, top: 0.3, height: 0.08)
    let findings = PhotoFindings(faces: [person])

    let plan = CropPlanner(photo: portrait, findings: findings).plan(for: post)

    let filled = try #require(plan.filledRect)
    let middle = Double(filled.x) + Double(filled.width) / 2
    #expect(abs(middle - middleX * Double(portrait.width)) <= 1, "The person is in the middle")
    #expect(filled.width == plan.rect.width && filled.height == plan.rect.height)
    #expect(filled.y >= 0 && filled.y + filled.height <= portrait.height)
    let reachesPast = side == .left ? filled.x < 0 : filled.x + filled.width > portrait.width
    #expect(reachesPast, "The crop reaches past the edge that gets filled")
}

@Test func personInTheMiddleNeedsNoFill() {
    let findings = PhotoFindings(faces: [face(middleX: 0.5, top: 0.3, height: 0.12)])
    #expect(CropPlanner(photo: landscape, findings: findings).plan(for: story).filledRect == nil)
}

@Test func cropSavedBeforeFillBackgroundDoesNotFill() throws {
    let saved = #"{"choice":{"original":{}},"area":{"x":0,"y":0,"width":0.5,"height":0.5}}"#
    let crop = try JSONDecoder().decode(CropEdit.self, from: Data(saved.utf8))
    #expect(!crop.fillsBackground)
    #expect(crop.area == Area(x: 0, y: 0, width: 0.5, height: 0.5))
}

@Test func groupOfThreeIsCentredWithNoFaceCut() {
    let group = [
        face(middleX: 0.35, top: 0.30, height: 0.10),
        face(middleX: 0.48, top: 0.28, height: 0.11),
        face(middleX: 0.61, top: 0.31, height: 0.10),
    ]
    let findings = PhotoFindings(faces: group)

    let plan = CropPlanner(photo: landscape, findings: findings).plan(for: post)

    let groupMiddle = (group[0].box.x + group[2].box.x + group[2].box.width) / 2
    #expect(offCentre(groupMiddle, in: plan.rect, on: landscape) <= 0.02)
    for person in group {
        #expect(holds(person.box, plan.rect, on: landscape))
    }
}

@Test func smallFacesInTheBackgroundAreIgnored() {
    let nearCamera = face(middleX: 0.5, top: 0.3, height: 0.2)
    let passerBy = face(middleX: 0.9, top: 0.4, height: 0.05)
    let findings = PhotoFindings(faces: [nearCamera, passerBy])

    let plan = CropPlanner(photo: landscape, findings: findings).plan(for: story)

    #expect(offCentre(0.5, in: plan.rect, on: landscape) <= 0.02)
}

@Test func tappedPersonCountsAlone() {
    let first = face(middleX: 0.3, top: 0.3, height: 0.12)
    let second = face(middleX: 0.7, top: 0.3, height: 0.12)
    let findings = PhotoFindings(faces: [first, second])
    let planner = CropPlanner(photo: landscape, findings: findings)

    let plan = planner.plan(for: story, tapped: Position(x: 0.7, y: 0.35))

    #expect(offCentre(0.7, in: plan.rect, on: landscape) <= 0.02)
}

@Test func withoutPeopleTheMainObjectIsCentred() {
    let object = Area(x: 0.6, y: 0.4, width: 0.1, height: 0.1)
    let findings = PhotoFindings(mainObject: object)

    let plan = CropPlanner(photo: landscape, findings: findings).plan(for: story)

    #expect(offCentre(0.65, in: plan.rect, on: landscape) <= 0.02)
}

@Test func withNothingFoundTheMiddleOfThePhotoIsKept() {
    let plan = CropPlanner(photo: landscape, findings: PhotoFindings()).plan(for: story)

    #expect(offCentre(0.5, in: plan.rect, on: landscape) <= 0.02)
    #expect(plan.rect.y == 0)
}

@Test func faceTouchingTheTopEdgeStartsTheCropAtTheTop() {
    let findings = PhotoFindings(faces: [face(middleX: 0.5, top: 0, height: 0.15)])

    let plan = CropPlanner(photo: landscape, findings: findings).plan(
        for: CropShape(width: 16, height: 9))

    #expect(plan.rect.y == 0)
}

@Test func wholeBodyIsCentredWhenItFits() {
    let person = face(middleX: 0.5, top: 0.2, height: 0.08)
    let body = Area(x: 0.4, y: 0.18, width: 0.2, height: 0.6)
    let findings = PhotoFindings(faces: [person], bodies: [body])

    let plan = CropPlanner(photo: portrait, findings: findings).plan(for: post)

    let bodyTop = Int(0.18 * 4_000)
    let bodyBottom = Int(0.78 * 4_000)
    #expect(plan.rect.y <= bodyTop)
    #expect(plan.rect.y + plan.rect.height >= bodyBottom)
}

@Test func randomPhotosAlwaysGetACropOfTheRightShapeInsideThePhoto() {
    var generator = SeededGenerator(seed: 2_026)
    for _ in 0..<10_000 {
        let photo = PixelSize(
            width: Int.random(in: 100...8_000, using: &generator),
            height: Int.random(in: 100...8_000, using: &generator))
        let shape = CropShape(
            width: Int.random(in: 1...20, using: &generator),
            height: Int.random(in: 1...20, using: &generator))
        let findings = randomCropFindings(using: &generator)
        let tapped =
            Bool.random(using: &generator)
            ? Position(x: Double.random(in: 0...1, using: &generator), y: 0.5) : nil

        let rect = CropPlanner(photo: photo, findings: findings).plan(for: shape, tapped: tapped)
            .rect

        #expect(rect.x >= 0 && rect.y >= 0 && rect.width >= 1 && rect.height >= 1)
        #expect(rect.x + rect.width <= photo.width && rect.y + rect.height <= photo.height)
        let exactHeight = Double(rect.width) * Double(shape.height) / Double(shape.width)
        #expect(abs(Double(rect.height) - exactHeight) <= 0.5)
    }
}

/// A made-up face with its box only, around a middle and from a top edge, as photo fractions.
private func face(middleX: Double, top: Double, height: Double) -> FaceFindings {
    let width = height * 0.75
    return FaceFindings(box: Area(x: middleX - width / 2, y: top, width: width, height: height))
}

/// How far the crop's middle is from a point, as a share of the crop's width.
private func offCentre(_ x: Double, in rect: PixelRect, on photo: PixelSize) -> Double {
    let middle = Double(rect.x) + Double(rect.width) / 2
    return abs(middle - x * Double(photo.width)) / Double(rect.width)
}

/// True when the area lies inside the crop, give or take one pixel of rounding.
private func holds(_ area: Area, _ rect: PixelRect, on photo: PixelSize) -> Bool {
    let box = area.pixels(on: photo)
    return box.x >= rect.x - 1 && box.y >= rect.y - 1
        && box.x + box.width <= rect.x + rect.width + 1
        && box.y + box.height <= rect.y + rect.height + 1
}

private func randomCropFindings(using generator: inout SeededGenerator) -> PhotoFindings {
    func randomArea() -> Area {
        // Some boxes reach past the edges, as Vision's sometimes do.
        Area(
            x: Double.random(in: -0.1...1, using: &generator),
            y: Double.random(in: -0.1...1, using: &generator),
            width: Double.random(in: 0.01...0.6, using: &generator),
            height: Double.random(in: 0.01...0.6, using: &generator))
    }
    let faces = (0..<Int.random(in: 0...4, using: &generator)).map { _ in
        FaceFindings(box: randomArea())
    }
    let bodies = (0..<Int.random(in: 0...3, using: &generator)).map { _ in randomArea() }
    let object = Bool.random(using: &generator) ? randomArea() : nil
    return PhotoFindings(faces: faces, bodies: bodies, mainObject: object)
}
