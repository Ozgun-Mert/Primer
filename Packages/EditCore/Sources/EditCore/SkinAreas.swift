import Foundation

/// The outlines that skin, teeth and eye retouching work inside, made from the face points.
///
/// Sizes are shares of the face's width and are start values.
public struct SkinAreas: Sendable {
    let face: FacePoints
    let makeup: MakeupAreas

    /// Prepares the outlines of one face on a photo of the given size.
    public init(face: FaceFindings, photo: PixelSize) {
        self.face = FacePoints(face, on: photo)
        makeup = MakeupAreas(face: face, photo: photo)
    }

    /// The face's width in pixels, which blurs and sizes are measured against.
    public var faceWidth: Double {
        face.width
    }

    /// The skin of the face: the outline of the cheeks and chin with the forehead above,
    /// without the eyes, eyebrows and lips.
    public var skin: MakeupOutline? {
        let contour = face.contour
        guard contour.count >= 5, face.sides.count == 2, face.outerLips.count >= 3,
            let first = contour.first, let last = contour.last,
            let browTop = face.sides.flatMap(\.eyebrow).map(\.y).min(),
            let chin = contour.map(\.y).max()
        else { return nil }
        let top = browTop - (chin - browTop) * 0.3
        let middle = PixelPoint(x: (first.x + last.x) / 2, y: (first.y + last.y) / 2)
        let forehead = (1..<12).map { step -> PixelPoint in
            let angle = Double(step) / 12 * Double.pi
            return PixelPoint(
                x: middle.x + (last.x - middle.x) * cos(angle),
                y: middle.y - (middle.y - top) * sin(angle))
        }
        let margin = face.width * 0.02
        let holes =
            face.sides.map { Self.grown(eyeAndBrow($0), by: margin) }
            + [Self.grown(face.outerLips, by: margin)]
        return MakeupOutline(edge: contour + forehead, holes: holes, softEdge: face.width * 0.04)
    }

    /// For each eye, the area under it and the cheek next to it, whose colour the area under
    /// the eye moves towards.
    public var underEyes: [(under: MakeupOutline, cheek: MakeupOutline)] {
        guard case .success(let cheeks) = makeup.outlines(for: .cheeks) else { return [] }
        return zip(face.sides, cheeks).compactMap { side, cheek in
            underEye(side).map { ($0, cheek) }
        }
    }

    /// The opening of the mouth, where the teeth show.
    public var mouthOpening: MakeupOutline? {
        guard face.innerLips.count >= 3 else { return nil }
        return MakeupOutline(
            edge: face.innerLips.smoothClosedCurve(), softEdge: face.width * 0.004)
    }

    /// The visible part of each eye, between the eyelids.
    public var eyes: [MakeupOutline] {
        face.sides.map { side in
            MakeupOutline(edge: side.eye.smoothClosedCurve(), softEdge: face.width * 0.004)
        }
    }

    /// A circle around each pupil, inside the eye, where a red eye shows.
    public var pupils: [MakeupOutline] {
        face.sides.compactMap { side in
            guard let pupil = side.pupil else { return nil }
            let radius = side.eye.width * 0.22
            let edge = (0..<20).map { step -> PixelPoint in
                let angle = Double(step) / 20 * 2 * Double.pi
                return PixelPoint(
                    x: pupil.x + radius * cos(angle), y: pupil.y + radius * sin(angle))
            }
            return MakeupOutline(edge: edge, softEdge: radius * 0.3)
        }
    }

    /// A band under the eye, as deep as half the eye's width in the middle, thinner at the ends.
    private func underEye(_ side: FaceSide) -> MakeupOutline? {
        let lower = side.lowerEyeEdge
        guard lower.count >= 3 else { return nil }
        let start = face.width * 0.01
        let depth = side.eye.width * 0.5
        let top = lower.map { PixelPoint(x: $0.x, y: $0.y + start) }
        let bottom = lower.enumerated().map { index, point in
            let share = Double(index) / Double(lower.count - 1)
            let taper = 0.3 + 0.7 * (1 - abs(share * 2 - 1))
            return PixelPoint(x: point.x, y: point.y + start + depth * taper)
        }
        return MakeupOutline(edge: top + bottom.reversed(), softEdge: depth * 0.45)
    }

    /// The eye and the eyebrow above it as one area, so retouching stays off both.
    private func eyeAndBrow(_ side: FaceSide) -> [PixelPoint] {
        let brow = side.eyebrow.sorted { $0.x < $1.x }
        return brow + side.lowerEyeEdge.reversed()
    }

    /// The closed line pushed outward from its middle by `margin` pixels.
    static func grown(_ shape: [PixelPoint], by margin: Double) -> [PixelPoint] {
        let middle = shape.middle
        return shape.map { point in
            let distance = point.distance(to: middle)
            guard distance > 0 else { return point }
            return point.moved(towards: middle, by: -margin / distance)
        }
    }
}
