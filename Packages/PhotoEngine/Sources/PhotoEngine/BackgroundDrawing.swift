import CoreGraphics
import CoreImage
import EditCore

/// Changes what lies behind the foreground mask: the person stays, the background changes.
///
/// The person is first taken out of the background and the gap filled with the background
/// nearby, so a blur never spreads the person's light into a glowing outline. Near the edge,
/// the person's colours come from the person, so single hairs don't keep a seam of the old
/// background.
enum BackgroundDrawing {
    /// A pixel counts as background in proportion to `1 - exclusion × mask`, so anything that
    /// is even a quarter person, such as hair, is left out when the background is gathered.
    static let exclusion = 4.0

    /// The gap left by the person is filled from blurs of these sizes, the smallest first, as
    /// shares of the picture's longer side.
    static let fillShares = [0.01, 0.04, 0.15]

    /// Along the edge, the person's own colour is taken from this close, as a share of the
    /// longer side.
    static let edgeColourShare = 0.006

    /// The mask values between which a pixel's colour changes from the person's nearby colour
    /// to its own.
    static let ownColourFrom = 0.3
    static let ownColourTo = 0.9

    /// The picture with the background changed as the edit says. `mask` covers the picture.
    static func applying(_ edit: BackgroundEdit, to picture: CIImage, mask: CIImage) -> CIImage {
        guard let share = edit.blurShare else { return picture }
        let side = max(picture.extent.width, picture.extent.height)
        let behind = blurred(emptied(picture, mask: mask), sigma: share * side)
        return person(of: picture, mask: mask, over: behind)
    }

    /// The background alone: where the person stood, the background nearby fills in.
    static func emptied(_ picture: CIImage, mask: CIImage) -> CIImage {
        let side = max(picture.extent.width, picture.extent.height)
        let background = scaled(mask, by: -exclusion, plus: 1)
        var filled = picture
        for share in fillShares.reversed() {
            filled = blurred(only(picture, where: background), sigma: share * side)
                .composited(over: filled)
        }
        return filled.cropped(to: picture.extent)
    }

    /// The person from the picture laid over a new background.
    static func person(of picture: CIImage, mask: CIImage, over background: CIImage) -> CIImage {
        let side = max(picture.extent.width, picture.extent.height)
        let surePerson = scaled(mask, by: exclusion, plus: 1 - exclusion)
        let nearbyPerson = blurred(only(picture, where: surePerson), sigma: edgeColourShare * side)
            .composited(over: picture)
        let span = ownColourTo - ownColourFrom
        let ownColour = scaled(mask, by: 1 / span, plus: -ownColourFrom / span)
        let front = blend(picture, over: nearbyPerson, mask: ownColour)
        return blend(front, over: background, mask: mask).cropped(to: picture.extent)
    }

    /// The picture blurred, with its edge pixels repeated so the edges don't fade.
    static func blurred(_ picture: CIImage, sigma: Double) -> CIImage {
        guard sigma > 0 else { return picture }
        return picture.clampedToExtent().applyingGaussianBlur(sigma: sigma)
            .cropped(to: picture.extent)
    }

    /// The picture where the mask is white, and see-through where it is black, so a blur
    /// averages only the pixels the mask chose.
    private static func only(_ picture: CIImage, where mask: CIImage) -> CIImage {
        blend(picture, over: CIImage.empty(), mask: mask).cropped(to: picture.extent)
    }

    /// `front` where the mask is white, `back` where it is black, and a mix in between.
    static func blend(_ front: CIImage, over back: CIImage, mask: CIImage) -> CIImage {
        front.applyingFilter(
            "CIBlendWithMask",
            parameters: [kCIInputBackgroundImageKey: back, kCIInputMaskImageKey: mask])
    }

    /// A grey mask changed to `factor × value + offset`, kept between 0 and 1.
    static func scaled(_ mask: CIImage, by factor: Double, plus offset: Double) -> CIImage {
        let row = CIVector(x: factor, y: 0, z: 0, w: 0)
        return mask.applyingFilter(
            "CIColorMatrix",
            parameters: [
                "inputRVector": row, "inputGVector": row, "inputBVector": row,
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
                "inputBiasVector": CIVector(x: offset, y: offset, z: offset, w: 0),
            ]
        ).applyingFilter(
            "CIColorClamp",
            parameters: [
                "inputMinComponents": CIVector(x: 0, y: 0, z: 0, w: 0),
                "inputMaxComponents": CIVector(x: 1, y: 1, z: 1, w: 1),
            ])
    }
}
