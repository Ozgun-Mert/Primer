import EditCore
import Foundation
import Testing

@Test func thereIsAtLeastOneRecording() {
    #expect(!recordingNames().isEmpty)
}

@Test(arguments: recordingNames())
func recordingOpensAndSurvivesSavingAgain(name: String) throws {
    let recording = try openRecording(named: name)

    let saved = try JSONEncoder().encode(recording)
    let loaded = try JSONDecoder().decode(RecordedFindings.self, from: saved)

    #expect(loaded == recording)
}

// Vision measures from the bottom left corner and Primer from the top left. If the conversion
// were wrong, the eyes would come out below the mouth.
@Test(arguments: recordingNames())
func eyesSitAboveTheMouth(name: String) throws {
    let recording = try openRecording(named: name)
    let faces = recording.olderFaceRequest.faces + recording.newerFaceRequest.faces

    for face in faces {
        let eyeHeight = averageY(of: face.leftEye + face.rightEye)
        let mouthHeight = averageY(of: face.outerLips)
        guard let eyeHeight, let mouthHeight else { continue }
        #expect(eyeHeight < mouthHeight)
    }
}

@Test func madeUpRecordingKeepsEveryPart() throws {
    let recording = try openRecording(named: "made-up-face.json")
    let face = try #require(recording.olderFaceRequest.faces.first)

    #expect(recording.photoWidth == 3_024)
    #expect(recording.photoHeight == 4_032)
    #expect(face.box == Area(x: 0.35, y: 0.25, width: 0.3, height: 0.4))
    let parts = [
        face.faceContour, face.leftEye, face.rightEye, face.leftEyebrow, face.rightEyebrow,
        face.nose, face.noseCrest, face.medianLine, face.outerLips, face.innerLips,
        face.leftPupil, face.rightPupil,
    ]
    #expect(parts.allSatisfy { !$0.isEmpty })
    #expect(recording.newerFaceRequest.bodies.count == 1)
}

/// The recordings sit in a folder next to this file, so a new one needs no change elsewhere.
private func recordingsFolder() -> URL {
    URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appendingPathComponent("RecordedFindings")
}

private func recordingNames() -> [String] {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: recordingsFolder().path))
    return (names ?? []).filter { $0.hasSuffix(".json") }.sorted()
}

private func openRecording(named name: String) throws -> RecordedFindings {
    let file = recordingsFolder().appendingPathComponent(name)
    return try JSONDecoder().decode(RecordedFindings.self, from: Data(contentsOf: file))
}

private func averageY(of points: [Position]) -> Double? {
    guard !points.isEmpty else { return nil }
    return points.map(\.y).reduce(0, +) / Double(points.count)
}
