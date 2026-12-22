/// Places a face in an ID photo the way the document asks: the head at its official height
/// and in the middle.
public struct IDPhotoPlanner: Sendable {
    /// The upright photo's size in pixels.
    public let photo: PixelSize

    /// Creates a planner for one photo.
    public init(photo: PixelSize) {
        self.photo = photo
    }

    /// The crop for one face, or nil without a face. `isTooClose` is true when the head is too
    /// large for the photo, so the person should step back from the camera.
    public func plan(for document: IDDocument, face: FaceFindings) -> (
        rect: PixelRect, isTooClose: Bool
    ) {
        let box = PixelBox(face.box, on: photo)
        let eyes = eyeLine(of: face, box: box)
        let chin = chinLine(of: face, box: box)
        let head = max(chin - eyes, 1) / IDDocument.eyesInHead
        let pixelsPerMillimetre = head / document.headHeight
        var width = document.width * pixelsPerMillimetre
        let height = document.height * pixelsPerMillimetre
        let fits = min(Double(photo.width) / width, Double(photo.height) / height)
        let isTooClose = fits < 1
        width *= min(fits, 1)
        let crown = chin - head
        let top = crown - document.headOutline.crown * height * min(fits, 1)
        let rect = document.shape.rect(width: width, middleX: box.middleX, top: top, on: photo)
        return (rect, isTooClose)
    }

    private func eyeLine(of face: FaceFindings, box: PixelBox) -> Double {
        let pupils = face.leftPupil + face.rightPupil
        let eyes = pupils.isEmpty ? face.leftEye + face.rightEye : pupils
        guard !eyes.isEmpty else { return box.minY + box.height * CropPeople.eyesInFaceBox }
        return eyes.map(\.y).reduce(0, +) / Double(eyes.count) * Double(photo.height)
    }

    /// The lowest point of the face's outline, or the bottom of its box.
    private func chinLine(of face: FaceFindings, box: PixelBox) -> Double {
        guard let lowest = face.faceContour.map(\.y).max() else { return box.maxY }
        return lowest * Double(photo.height)
    }
}
