import Foundation

/// Why makeup can't go on a face, so the screen can say so instead of painting in the wrong place.
public enum MakeupProblem: Error, Equatable, Sendable {
    /// Face detection didn't find the points of this part.
    case partNotFound

    /// The face is turned too far to one side.
    case turnedAway

    /// Most of the area isn't skin or lips, for example because a hand covers it.
    case covered
}

/// The outlines of makeup on one face, made from the points that face detection found.
///
/// Sizes are shares of the face's width and are start values.
public struct MakeupAreas: Sendable {
    /// One eye is at least this share as wide as the other on a face that looks at the camera.
    static let smallestEyeShare = 0.55

    let face: FacePoints

    /// Prepares the outlines of one face on a photo of the given size.
    public init(face: FaceFindings, photo: PixelSize) {
        self.face = FacePoints(face, on: photo)
    }

    /// The outlines of a part: one for the lips, one for each side for the rest.
    public func outlines(for part: MakeupPart) -> Result<[MakeupOutline], MakeupProblem> {
        if let problem = turnedAwayProblem { return .failure(problem) }
        let outlines: [MakeupOutline]
        switch part {
        case .lips: outlines = [lips].compactMap { $0 }
        case .cheeks: outlines = face.sides.compactMap(cheek)
        case .eyelids: outlines = face.sides.compactMap(eyelid)
        case .eyeliner: outlines = face.sides.compactMap(eyeliner)
        case .eyebrows: outlines = face.sides.compactMap(eyebrow)
        }
        let wanted = part == .lips ? 1 : 2
        return outlines.count == wanted ? .success(outlines) : .failure(.partNotFound)
    }

    /// A face turned to one side shows one eye much narrower than the other.
    private var turnedAwayProblem: MakeupProblem? {
        let widths = face.sides.map(\.eye.width)
        guard widths.count == 2, let narrow = widths.min(), let wide = widths.max(), wide > 0
        else { return .partNotFound }
        return narrow / wide < Self.smallestEyeShare ? .turnedAway : nil
    }

    /// The lips, without the opening of the mouth.
    private var lips: MakeupOutline? {
        guard face.outerLips.count >= 3 else { return nil }
        let opening = face.innerLips.count >= 3 ? [face.innerLips.smoothClosedCurve()] : []
        return MakeupOutline(
            edge: face.outerLips.smoothClosedCurve(), holes: opening,
            softEdge: face.width * 0.008)
    }

    /// A soft round area on the cheek, below the eye and towards the side of the face.
    private func cheek(_ side: FaceSide) -> MakeupOutline? {
        guard let noseBottom = face.nose.map(\.y).max(), let outside = side.outerEdge else {
            return nil
        }
        let eye = side.eye.middle
        let centre = PixelPoint(
            x: eye.x + (outside.x - eye.x) * 0.25, y: eye.y + (noseBottom - eye.y) * 0.65)
        let (wide, high) = (face.width * 0.12, face.width * 0.09)
        let edge = (0..<24).map { step in
            let angle = Double(step) / 24 * 2 * Double.pi
            return PixelPoint(x: centre.x + wide * cos(angle), y: centre.y + high * sin(angle))
        }
        return MakeupOutline(edge: edge, softEdge: wide * 0.9)
    }

    /// The eyelid, from the upper edge of the eye about halfway up to the eyebrow.
    private func eyelid(_ side: FaceSide) -> MakeupOutline? {
        let upper = side.upperEyeEdge
        guard upper.count >= 3, let browBottom = side.eyebrow.map(\.y).max() else { return nil }
        let height = max(upper.map(\.y).min().map { $0 - browBottom } ?? 0, 0) * 0.6
        guard height > 0 else { return nil }
        let raised = upper.enumerated().map { index, point in
            PixelPoint(x: point.x, y: point.y - height * Self.taper(index, of: upper.count))
        }
        return MakeupOutline(edge: upper + raised.reversed(), softEdge: height * 0.45)
    }

    /// A thin line along the upper edge of the eye, thicker towards the outer corner.
    private func eyeliner(_ side: FaceSide) -> MakeupOutline? {
        let upper = side.upperEyeEdge
        guard upper.count >= 3 else { return nil }
        let thickest = face.width * 0.012
        let innerFirst = side.innerCornerIsFirst(of: upper)
        let raised = upper.enumerated().map { index, point in
            let share = Double(index) / Double(upper.count - 1)
            let thickness = thickest * (0.3 + 0.7 * (innerFirst ? share : 1 - share))
            return PixelPoint(x: point.x, y: point.y - thickness)
        }
        return MakeupOutline(edge: upper + raised.reversed(), softEdge: thickest * 0.35)
    }

    /// A band along the eyebrow, thicker at the inner end than at the tail.
    private func eyebrow(_ side: FaceSide) -> MakeupOutline? {
        let line = side.eyebrow.sorted { $0.x < $1.x }
        guard line.count >= 2 else { return nil }
        let thickest = face.width * 0.035
        let innerFirst = side.innerCornerIsFirst(of: line)
        func offset(_ sign: Double) -> [PixelPoint] {
            line.enumerated().map { index, point in
                let share = Double(index) / Double(line.count - 1)
                let thickness = thickest * (0.5 + 0.5 * (innerFirst ? 1 - share : share))
                return PixelPoint(x: point.x, y: point.y + sign * thickness / 2)
            }
        }
        return MakeupOutline(edge: offset(-1) + offset(1).reversed(), softEdge: thickest * 0.3)
    }

    /// 1 in the middle of a line of points, less towards both ends.
    private static func taper(_ index: Int, of count: Int) -> Double {
        let share = Double(index) / Double(max(count - 1, 1))
        return 0.35 + 0.65 * (1 - abs(share * 2 - 1))
    }
}
