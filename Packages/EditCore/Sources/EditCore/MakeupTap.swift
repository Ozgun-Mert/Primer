/// What a tap on the photo means for makeup: which face, and which part of it.
public struct MakeupTap: Equatable, Sendable {
    /// A tap this close to a part, as a share of the face's width, still counts, because lips
    /// and eyebrows are small under a finger. Start value.
    static let reach = 0.04

    /// The tapped face.
    public var face: FaceFindings

    /// The tapped part, or nil for somewhere else on the face.
    public var part: MakeupPart?

    /// True when the tap is on the opening of the mouth, where the teeth show.
    public var onTeeth = false

    /// The face and part at a point of the upright photo, or nil if the tap missed every face.
    ///
    /// With faces next to each other, the one whose box has its middle nearest to the tap wins.
    public static func at(
        _ position: Position, faces: [FaceFindings], photo: PixelSize
    ) -> MakeupTap? {
        let point = position.pixels(on: photo)
        let hit = faces.filter { face in
            let box = face.box.pixels(on: photo)
            let margin = Double(box.width) * 0.1
            return point.x >= Double(box.x) - margin
                && point.x <= Double(box.x + box.width) + margin
                && point.y >= Double(box.y) - margin
                && point.y <= Double(box.y + box.height) + margin
        }
        let nearest = hit.min { first, second in
            middle(of: first, on: photo).distance(to: point)
                < middle(of: second, on: photo).distance(to: point)
        }
        guard let face = nearest else { return nil }
        let mouth = SkinAreas(face: face, photo: photo).mouthOpening
        let teethReach = face.box.width * Double(photo.width) * 0.01
        let onTeeth =
            mouth.map {
                MakeupOutline.contains(point, in: $0.edge)
                    || MakeupOutline.distance(from: point, to: $0.edge) <= teethReach
            } ?? false
        return MakeupTap(
            face: face, part: part(at: point, of: face, photo: photo), onTeeth: onTeeth)
    }

    /// The part under the point, checked from the smallest part to the largest.
    private static func part(
        at point: PixelPoint, of face: FaceFindings, photo: PixelSize
    ) -> MakeupPart? {
        let areas = MakeupAreas(face: face, photo: photo)
        let reach = face.box.width * Double(photo.width) * Self.reach
        let order: [MakeupPart] = [.lips, .eyeliner, .eyebrows, .eyelids, .cheeks]
        return order.first { part in
            guard case .success(let outlines) = areas.outlines(for: part) else { return false }
            return outlines.contains { outline in
                MakeupOutline.contains(point, in: outline.edge)
                    || MakeupOutline.distance(from: point, to: outline.edge) <= reach
            }
        }.map { $0 == .eyeliner ? .eyelids : $0 }
    }

    private static func middle(of face: FaceFindings, on photo: PixelSize) -> PixelPoint {
        Position(x: face.box.x + face.box.width / 2, y: face.box.y + face.box.height / 2)
            .pixels(on: photo)
    }
}
