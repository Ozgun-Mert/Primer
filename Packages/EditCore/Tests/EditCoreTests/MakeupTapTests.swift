import EditCore
import Testing

private let photo = PixelSize(width: 3_024, height: 4_032)

private func madeUpFace() throws -> FaceFindings {
    try #require(try openRecording(named: "made-up-face.json").olderFaceRequest.faces.first)
}

/// The same face moved sideways by a share of the photo's width.
private func moved(_ face: FaceFindings, by shift: Double) -> FaceFindings {
    func move(_ points: [Position]) -> [Position] {
        points.map { Position(x: $0.x + shift, y: $0.y) }
    }
    var moved = face
    moved.box.x += shift
    moved.faceContour = move(face.faceContour)
    moved.leftEye = move(face.leftEye)
    moved.rightEye = move(face.rightEye)
    moved.leftEyebrow = move(face.leftEyebrow)
    moved.rightEyebrow = move(face.rightEyebrow)
    moved.nose = move(face.nose)
    moved.outerLips = move(face.outerLips)
    moved.innerLips = move(face.innerLips)
    return moved
}

@Test(arguments: [
    (Position(x: 0.5, y: 0.534), MakeupPart.lips),
    (Position(x: 0.5, y: 0.55), MakeupPart.lips),
    (Position(x: 0.44, y: 0.342), MakeupPart.eyebrows),
    (Position(x: 0.44, y: 0.36), MakeupPart.eyelids),
    (Position(x: 0.42, y: 0.44), MakeupPart.cheeks),
])
func tappingAPartOpensThatPart(position: Position, part: MakeupPart) throws {
    let face = try madeUpFace()

    let tap = MakeupTap.at(position, faces: [face], photo: photo)

    #expect(tap?.part == part)
}

@Test func tappingTheForeheadChoosesTheFaceWithoutAPart() throws {
    let face = try madeUpFace()

    let tap = try #require(MakeupTap.at(Position(x: 0.5, y: 0.28), faces: [face], photo: photo))

    #expect(tap.face == face)
    #expect(tap.part == nil)
}

@Test func tappingBesideEveryFaceMeansNoFace() throws {
    #expect(MakeupTap.at(Position(x: 0.05, y: 0.9), faces: [try madeUpFace()], photo: photo) == nil)
}

@Test func withSeveralFacesTheTappedOneIsChosen() throws {
    let left = moved(try madeUpFace(), by: -0.2)
    let right = moved(try madeUpFace(), by: 0.2)

    let tap = MakeupTap.at(Position(x: 0.7, y: 0.534), faces: [left, right], photo: photo)

    #expect(tap?.face == right)
    #expect(tap?.part == .lips)
}

@Test func strengthOfAPartWithoutAShadeIsZero() throws {
    let face = try madeUpFace()
    var makeup = MakeupEdit()

    makeup[strength: face, .lips] = 0.8

    #expect(makeup[strength: face, .lips] == 0)
    #expect(makeup.faces.isEmpty)
}
