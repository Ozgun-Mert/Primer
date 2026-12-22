/// Steps 1 and 2 of smart crop from docs/ARCHITECTURE.md, section 6: who counts, and where
/// the middle of the photo is.
struct CropPeople {
    /// Faces smaller than this share of the tallest face belong to passers-by in the background.
    static let smallestCountedFace = 0.4

    /// Without points for the eyes, they sit about this far down the face box.
    static let eyesInFaceBox = 0.4

    /// The boxes of the faces that count, in pixels.
    let faces: [PixelBox]

    /// The eye line of each counted face, in pixels from the top.
    let eyeLines: [Double]

    /// The bodies of the people who count, in pixels.
    let bodies: [PixelBox]

    /// The main object, when there is no person.
    let mainObject: PixelBox?

    /// Picks the people who count: the tapped person, otherwise everyone near the camera.
    init(findings: PhotoFindings, photo: PixelSize, tapped: Position?) {
        let allFaces = findings.faces.map { PixelBox($0.box, on: photo) }
        let allBodies = findings.bodies.map { PixelBox($0, on: photo) }
        let chosen = Self.chooseFaces(allFaces, bodies: allBodies, photo: photo, tapped: tapped)
        faces = chosen.map { allFaces[$0] }
        eyeLines = chosen.map { Self.eyeLine(of: findings.faces[$0], on: photo) }
        bodies = Self.bodies(of: faces, among: allBodies, photo: photo, tapped: tapped)
        mainObject = findings.mainObject.map { PixelBox($0, on: photo) }
    }

    /// The point to put in the middle, in pixels: the counted faces, then the bodies,
    /// then the main object, then the middle of the photo.
    func middle(of photo: PixelSize) -> (x: Double, y: Double) {
        let wholePhoto = PixelBox(
            minX: 0, minY: 0, maxX: Double(photo.width), maxY: Double(photo.height))
        let around =
            PixelBox.around(faces) ?? PixelBox.around(bodies) ?? mainObject ?? wholePhoto
        let kept = around.kept(on: photo)
        return (kept.middleX, kept.middleY)
    }

    /// The indexes of the faces that count.
    private static func chooseFaces(
        _ faces: [PixelBox], bodies: [PixelBox], photo: PixelSize, tapped: Position?
    ) -> [Int] {
        if let tapped {
            let x = tapped.x * Double(photo.width)
            let y = tapped.y * Double(photo.height)
            if let hit = faces.firstIndex(where: { $0.contains(x: x, y: y) }) {
                return [hit]
            }
            if let body = bodies.first(where: { $0.contains(x: x, y: y) }) {
                return faces.indices.filter {
                    body.contains(x: faces[$0].middleX, y: faces[$0].middleY)
                }
            }
        }
        let tallest = faces.map(\.height).max() ?? 0
        return faces.indices.filter { faces[$0].height >= tallest * smallestCountedFace }
    }

    /// The bodies of the counted faces. Without faces, the tapped body or everyone near the
    /// camera.
    private static func bodies(
        of faces: [PixelBox], among bodies: [PixelBox], photo: PixelSize, tapped: Position?
    ) -> [PixelBox] {
        guard faces.isEmpty else {
            return bodies.filter { body in
                faces.contains { body.contains(x: $0.middleX, y: $0.middleY) }
            }
        }
        if let tapped,
            let body = bodies.first(where: {
                $0.contains(x: tapped.x * Double(photo.width), y: tapped.y * Double(photo.height))
            })
        {
            return [body]
        }
        let tallest = bodies.map(\.height).max() ?? 0
        return bodies.filter { $0.height >= tallest * smallestCountedFace }
    }

    /// Halfway between the pupils, or the eyes, or an estimate from the face box.
    private static func eyeLine(of face: FaceFindings, on photo: PixelSize) -> Double {
        let pupils = face.leftPupil + face.rightPupil
        let eyes = pupils.isEmpty ? face.leftEye + face.rightEye : pupils
        guard !eyes.isEmpty else {
            return (face.box.y + face.box.height * eyesInFaceBox) * Double(photo.height)
        }
        let average = eyes.map(\.y).reduce(0, +) / Double(eyes.count)
        return average * Double(photo.height)
    }
}
