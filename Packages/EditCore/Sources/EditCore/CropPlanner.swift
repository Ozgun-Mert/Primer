/// Smart crop: finds the part of a photo that puts the people in the middle, for one shape.
///
/// This is pure maths, following docs/ARCHITECTURE.md, section 6. The percentages are start
/// values, which tests on real photos may change.
public struct CropPlanner: Sendable {
    /// Below this share of the largest width, centring would cut off too much of the photo.
    static let smallestCentredShare = 0.75

    /// Photographers put the eyes about this far down the picture.
    static let eyeLineFromTop = 0.38

    /// Room for hair above a face, as a share of the face's height.
    static let roomForHair = 0.6

    /// Room for the chin below a face box, as a share of the face's height.
    static let roomForChin = 0.2

    /// The upright photo's size in pixels.
    public let photo: PixelSize

    /// What Vision found in the photo.
    public let findings: PhotoFindings

    /// Creates a planner for one photo and what was found in it.
    public init(photo: PixelSize, findings: PhotoFindings) {
        self.photo = photo
        self.findings = findings
    }

    /// The crop of the given shape that puts the people in the middle.
    ///
    /// With `tapped`, the person at that position counts alone.
    public func plan(for shape: CropShape, tapped: Position? = nil) -> CropPlan {
        let people = CropPeople(findings: findings, photo: photo, tapped: tapped)
        let middle = people.middle(of: photo)
        let largest = largestWidth(for: shape)
        let centred = min(largest, 2 * min(middle.x, Double(photo.width) - middle.x))

        var width = centred
        var fillSide: CropSide?
        if centred < largest * Self.smallestCentredShare {
            width = largest * Self.smallestCentredShare
            fillSide = middle.x < Double(photo.width) / 2 ? .left : .right
        }
        let height = width / shape.widthPerHeight
        var crop = PixelBox(
            minX: middle.x - width / 2,
            minY: top(for: people, height: height, middleY: middle.y),
            maxX: middle.x + width / 2,
            maxY: 0
        )
        crop.maxY = crop.minY + height
        crop = keepingFacesWhole(people.faces, in: crop, shape: shape, largestWidth: largest)
        let rect = shape.rect(width: crop.width, middleX: crop.middleX, top: crop.minY, on: photo)
        // With Fill background, the crop keeps the people in the middle and reaches past the
        // edge, where a soft copy of the background fills in.
        let filled = fillSide.map { _ in
            shape.filledRect(width: crop.width, middleX: middle.x, top: crop.minY, on: photo)
        }
        return CropPlan(rect: rect, fillBackgroundSide: fillSide, filledRect: filled)
    }

    /// Step 3: the width of the biggest crop of this shape that fits into the photo.
    func largestWidth(for shape: CropShape) -> Double {
        min(Double(photo.width), Double(photo.height) * shape.widthPerHeight)
    }

    /// Step 6: the eyes 38% below the top, or the whole body in the middle when it fits.
    private func top(for people: CropPeople, height: Double, middleY: Double) -> Double {
        if let body = PixelBox.around(people.bodies)?.kept(on: photo), body.height <= height {
            return body.middleY - height / 2
        }
        guard !people.eyeLines.isEmpty else { return middleY - height / 2 }
        let eyeLine = people.eyeLines.reduce(0, +) / Double(people.eyeLines.count)
        return eyeLine - height * Self.eyeLineFromTop
    }

    /// Step 7: moves the crop, and enlarges it if needed, until every counted face fits with
    /// room for hair and chin. Then keeps it inside the photo.
    private func keepingFacesWhole(
        _ faces: [PixelBox], in crop: PixelBox, shape: CropShape, largestWidth: Double
    ) -> PixelBox {
        var crop = crop
        if let needed = PixelBox.around(faces.map(withHairAndChin))?.kept(on: photo) {
            let width = min(
                max(crop.width, needed.width, needed.height * shape.widthPerHeight), largestWidth)
            let height = width / shape.widthPerHeight
            crop = PixelBox(
                minX: crop.middleX - width / 2, minY: crop.minY,
                maxX: crop.middleX + width / 2, maxY: crop.minY + height)
            crop = shifted(crop, toContain: needed)
        }
        return shifted(crop, intoPhotoOf: photo)
    }

    private func withHairAndChin(_ face: PixelBox) -> PixelBox {
        PixelBox(
            minX: face.minX,
            minY: face.minY - face.height * Self.roomForHair,
            maxX: face.maxX,
            maxY: face.maxY + face.height * Self.roomForChin
        )
    }

    /// Moves the crop as little as possible so that it holds the needed box. When the box is
    /// larger than the crop, the crop covers its top left, so hair and the left face stay.
    private func shifted(_ crop: PixelBox, toContain needed: PixelBox) -> PixelBox {
        var moveX = 0.0
        if crop.maxX < needed.maxX { moveX = needed.maxX - crop.maxX }
        if crop.minX + moveX > needed.minX { moveX = needed.minX - crop.minX }
        var moveY = 0.0
        if crop.maxY < needed.maxY { moveY = needed.maxY - crop.maxY }
        if crop.minY + moveY > needed.minY { moveY = needed.minY - crop.minY }
        return PixelBox(
            minX: crop.minX + moveX, minY: crop.minY + moveY,
            maxX: crop.maxX + moveX, maxY: crop.maxY + moveY)
    }

    /// Moves the crop the shortest way into the photo. It is never larger than the photo.
    private func shifted(_ crop: PixelBox, intoPhotoOf photo: PixelSize) -> PixelBox {
        let minX = min(max(crop.minX, 0), Double(photo.width) - crop.width)
        let minY = min(max(crop.minY, 0), Double(photo.height) - crop.height)
        return PixelBox(
            minX: minX, minY: minY, maxX: minX + crop.width, maxY: minY + crop.height)
    }
}
