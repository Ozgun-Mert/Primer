/// The points of one face in pixels, ready for drawing outlines.
struct FacePoints: Sendable {
    let width: Double
    let middleX: Double
    let outerLips: [PixelPoint]
    let innerLips: [PixelPoint]
    let nose: [PixelPoint]
    let contour: [PixelPoint]
    let sides: [FaceSide]

    init(_ face: FaceFindings, on photo: PixelSize) {
        func pixels(_ points: [Position]) -> [PixelPoint] { points.map { $0.pixels(on: photo) } }
        width = face.box.width * Double(photo.width)
        middleX = (face.box.x + face.box.width / 2) * Double(photo.width)
        outerLips = pixels(face.outerLips)
        innerLips = pixels(face.innerLips)
        nose = pixels(face.nose)
        let contour = pixels(face.faceContour)
        self.contour = contour
        let middleX = middleX
        let pupils = [face.leftPupil.first, face.rightPupil.first].map { $0?.pixels(on: photo) }
        sides = zip(
            [(face.leftEye, face.leftEyebrow), (face.rightEye, face.rightEyebrow)], pupils
        )
        .map { parts, pupil in
            var side = FaceSide(eye: pixels(parts.0), eyebrow: pixels(parts.1), middleX: middleX)
            side.pupil = pupil
            return side
        }
        .filter { $0.eye.count >= 3 && $0.eyebrow.count >= 2 }
        .map { $0.with(contour: contour) }
    }
}

/// The eye and eyebrow on one side of a face, in pixels.
struct FaceSide: Sendable {
    let eye: [PixelPoint]
    let eyebrow: [PixelPoint]
    let middleX: Double
    var outerEdge: PixelPoint?
    var pupil: PixelPoint?

    init(eye: [PixelPoint], eyebrow: [PixelPoint], middleX: Double) {
        self.eye = eye
        self.eyebrow = eyebrow
        self.middleX = middleX
    }

    /// The same side with the point of the face's outline that lies level with the eye's
    /// lower half, on this side of the face.
    func with(contour: [PixelPoint]) -> FaceSide {
        var side = self
        let eyeMiddle = eye.middle
        let onThisSide = contour.filter { ($0.x < middleX) == (eyeMiddle.x < middleX) }
        side.outerEdge = onThisSide.min { abs($0.y - eyeMiddle.y) < abs($1.y - eyeMiddle.y) }
        return side
    }

    /// The upper edge of the eye, from one corner to the other, left to right.
    var upperEyeEdge: [PixelPoint] {
        guard let left = eye.min(by: { $0.x < $1.x }), let right = eye.max(by: { $0.x < $1.x })
        else { return [] }
        let slope = (right.y - left.y) / max(right.x - left.x, 1)
        let upper = eye.filter { point in
            point != left && point != right && point.y < left.y + slope * (point.x - left.x)
        }
        return [left] + upper.sorted { $0.x < $1.x } + [right]
    }

    /// The lower edge of the eye, from one corner to the other, left to right.
    var lowerEyeEdge: [PixelPoint] {
        guard let left = eye.min(by: { $0.x < $1.x }), let right = eye.max(by: { $0.x < $1.x })
        else { return [] }
        let slope = (right.y - left.y) / max(right.x - left.x, 1)
        let lower = eye.filter { point in
            point != left && point != right && point.y > left.y + slope * (point.x - left.x)
        }
        return [left] + lower.sorted { $0.x < $1.x } + [right]
    }

    /// Whether the first of the left-to-right points is the one nearer the nose.
    func innerCornerIsFirst(of line: [PixelPoint]) -> Bool {
        guard let first = line.first, let last = line.last else { return true }
        return abs(first.x - middleX) < abs(last.x - middleX)
    }
}
