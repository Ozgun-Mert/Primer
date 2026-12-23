import EditCore
import Foundation
import Testing

private let photo = PixelSize(width: 3_024, height: 4_032)

private func madeUpFace() throws -> FaceFindings {
    let recording = try openRecording(named: "made-up-face.json")
    return try #require(recording.olderFaceRequest.faces.first)
}

private func outlines(_ part: MakeupPart, of face: FaceFindings) throws -> [MakeupOutline] {
    try MakeupAreas(face: face, photo: photo).outlines(for: part).get()
}

private func coverage(_ outlines: [MakeupOutline], at position: Position) -> Double {
    let point = position.pixels(on: photo)
    return outlines.map { $0.coverage(x: Int(point.x), y: Int(point.y)) }.max() ?? 0
}

@Test(arguments: recordingNames())
func everyPartHasItsOutlinesOnEveryRecording(name: String) throws {
    let recording = try openRecording(named: name)
    let size = PixelSize(width: recording.photoWidth, height: recording.photoHeight)
    for face in recording.olderFaceRequest.faces {
        let areas = MakeupAreas(face: face, photo: size)
        for part in MakeupPart.allCases {
            switch areas.outlines(for: part) {
            case .success(let outlines): #expect(outlines.count == (part == .lips ? 1 : 2))
            case .failure(let problem): #expect(problem == .turnedAway, "\(name): \(part)")
            }
        }
    }
}

@Test func lipstickLeavesTheOpeningOfTheMouthClean() throws {
    let face = try madeUpFace()
    let lips = try outlines(.lips, of: face)

    #expect(coverage(lips, at: Position(x: 0.5, y: 0.55)) == 0, "The teeth stay clean")
    #expect(coverage(lips, at: Position(x: 0.5, y: 0.534)) == 1, "The upper lip gets colour")
    #expect(coverage(lips, at: Position(x: 0.5, y: 0.566)) == 1, "The lower lip gets colour")
    #expect(coverage(lips, at: Position(x: 0.5, y: 0.585)) == 0, "The chin stays clean")
}

@Test func eyeMakeupStaysOffTheEye() throws {
    let face = try madeUpFace()
    let pupil = try #require(face.leftPupil.first)

    for part in [MakeupPart.eyelids, .eyeliner, .eyebrows] {
        #expect(coverage(try outlines(part, of: face), at: pupil) == 0, "\(part)")
    }
}

@Test func eyelidsSitBetweenTheEyeAndTheEyebrow() throws {
    let face = try madeUpFace()
    let lids = try outlines(.eyelids, of: face)

    #expect(coverage(lids, at: Position(x: 0.44, y: 0.36)) > 0.5)
    #expect(coverage(lids, at: Position(x: 0.44, y: 0.336)) == 0, "Above the eyebrow")
}

@Test func eyelinerFollowsTheUpperEdgeOfTheEye() throws {
    let face = try madeUpFace()
    let liner = try outlines(.eyeliner, of: face)

    #expect(coverage(liner, at: Position(x: 0.44, y: 0.3672)) > 0)
    #expect(coverage(liner, at: Position(x: 0.44, y: 0.355)) == 0, "Well above the eye")
}

@Test func eyebrowsCoverTheEyebrowPoints() throws {
    let face = try madeUpFace()
    let brows = try outlines(.eyebrows, of: face)

    for point in face.leftEyebrow.dropFirst().dropLast() + face.rightEyebrow.dropFirst().dropLast()
    {
        #expect(coverage(brows, at: point) > 0.5)
    }
}

@Test func blushSitsOnBothCheeksBelowTheEyes() throws {
    let face = try madeUpFace()
    let cheeks = try outlines(.cheeks, of: face)
    let middles = cheeks.map { outline in
        outline.edge.reduce(0) { $0 + $1.y } / Double(outline.edge.count) / 4_032
    }

    #expect(middles.allSatisfy { $0 > 0.39 && $0 < 0.52 })
    #expect(coverage(cheeks, at: Position(x: 0.5, y: 0.45)) == 0, "The nose stays clean")
}

@Test func faceTurnedToTheSideGetsNoMakeup() throws {
    var face = try madeUpFace()
    face.rightEye = face.rightEye.map { Position(x: 0.56 + ($0.x - 0.56) * 0.4, y: $0.y) }

    let result = MakeupAreas(face: face, photo: photo).outlines(for: .lips)

    #expect(throws: MakeupProblem.turnedAway) { try result.get() }
}

@Test func missingPointsAreSaidInsteadOfGuessed() throws {
    var face = try madeUpFace()
    face.outerLips = []

    let result = MakeupAreas(face: face, photo: photo).outlines(for: .lips)

    #expect(throws: MakeupProblem.partNotFound) { try result.get() }
}
