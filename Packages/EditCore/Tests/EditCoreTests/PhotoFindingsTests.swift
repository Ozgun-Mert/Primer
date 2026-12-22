import EditCore
import Foundation
import Testing

@Test func findingsAreTheSameAfterSavingAndLoading() throws {
    var generator = SeededGenerator(seed: 7)
    for _ in 0..<200 {
        let findings = randomFindings(using: &generator)

        let saved = try JSONEncoder().encode(findings)
        let loaded = try JSONDecoder().decode(PhotoFindings.self, from: saved)

        #expect(loaded == findings)
    }
}

@Test func photoWithoutPeopleHasNoFindings() throws {
    let saved = try JSONEncoder().encode(PhotoFindings())
    let loaded = try JSONDecoder().decode(PhotoFindings.self, from: saved)

    #expect(loaded.faces.isEmpty)
    #expect(loaded.bodies.isEmpty)
}

@Test func newFaceHasOnlyItsBox() {
    let box = Area(x: 0.1, y: 0.2, width: 0.3, height: 0.4)

    let face = FaceFindings(box: box)

    #expect(face.box == box)
    #expect(face.outerLips.isEmpty)
    #expect(face.leftEye.isEmpty)
}

private func randomFindings(using generator: inout SeededGenerator) -> PhotoFindings {
    let faces = (0..<Int.random(in: 0...4, using: &generator)).map { _ in
        randomFace(using: &generator)
    }
    let bodies = (0..<Int.random(in: 0...4, using: &generator)).map { _ in
        randomArea(using: &generator)
    }
    return PhotoFindings(faces: faces, bodies: bodies)
}

private func randomFace(using generator: inout SeededGenerator) -> FaceFindings {
    var face = FaceFindings(box: randomArea(using: &generator))
    face.faceContour = randomPositions(using: &generator)
    face.leftEye = randomPositions(using: &generator)
    face.rightEye = randomPositions(using: &generator)
    face.outerLips = randomPositions(using: &generator)
    face.innerLips = randomPositions(using: &generator)
    face.leftPupil = randomPositions(using: &generator)
    return face
}

private func randomArea(using generator: inout SeededGenerator) -> Area {
    Area(
        x: Double.random(in: 0...1, using: &generator),
        y: Double.random(in: 0...1, using: &generator),
        width: Double.random(in: 0...1, using: &generator),
        height: Double.random(in: 0...1, using: &generator)
    )
}

private func randomPositions(using generator: inout SeededGenerator) -> [Position] {
    (0..<Int.random(in: 0...20, using: &generator)).map { _ in
        Position(
            x: Double.random(in: -0.1...1.1, using: &generator),
            y: Double.random(in: -0.1...1.1, using: &generator)
        )
    }
}
