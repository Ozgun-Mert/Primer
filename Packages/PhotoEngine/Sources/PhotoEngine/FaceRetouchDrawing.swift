import CoreGraphics
import CoreImage
import EditCore
import ImageIO

/// Where outlines measured on the upright photo land on this picture's own pixels.
struct Placement {
    let upright: PixelSize
    let orientation: CGImagePropertyOrientation
    let stored: PixelSize

    /// The outline on this picture's pixels.
    func onPicture(_ outline: MakeupOutline) -> MakeupOutline {
        MakeupDrawing.stored(outline, upright: upright, orientation: orientation)
    }

    /// The pixels the outlines can touch, grown by `margin` on every side and clipped to the
    /// picture.
    func area(of outlines: [MakeupOutline], margin: Int = 0) -> PixelRect? {
        let bounds = outlines.compactMap { $0.pixelBounds(on: stored) }
        guard let left = bounds.map(\.x).min(), let top = bounds.map(\.y).min(),
            let right = bounds.map({ $0.x + $0.width }).max(),
            let bottom = bounds.map({ $0.y + $0.height }).max()
        else { return nil }
        let minX = max(left - margin, 0)
        let minY = max(top - margin, 0)
        let maxX = min(right + margin, stored.width)
        let maxY = min(bottom + margin, stored.height)
        return PixelRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}

/// Draws one face's skin, teeth and eye retouching with EditCore's maths.
struct FaceRetouchDrawing {
    let context: CIContext
    let areas: SkinAreas
    let place: Placement

    func applying(_ retouch: FaceRetouch, to picture: CIImage) -> CIImage {
        var picture = picture
        if retouch.evenSkin > 0 { picture = evening(picture, amount: retouch.evenSkin) }
        if retouch.darkCircles > 0 { picture = lifting(picture, amount: retouch.darkCircles) }
        return picture
    }

    private func evening(_ picture: CIImage, amount: Double) -> CIImage {
        guard let skin = areas.skin.map(place.onPicture) else { return picture }
        let reach = SkinRetoucher.reach(faceWidth: areas.faceWidth)
        guard let area = place.area(of: [skin], margin: reach) else { return picture }
        return PatchDrawing(context: context).painting(picture, in: area) { patch in
            SkinRetoucher.evening(
                patch, inside: skin, faceWidth: areas.faceWidth, amount: amount)
        }
    }

    private func lifting(_ picture: CIImage, amount: Double) -> CIImage {
        var picture = picture
        for (under, cheek) in areas.underEyes {
            let (storedUnder, storedCheek) = (place.onPicture(under), place.onPicture(cheek))
            guard let area = place.area(of: [storedUnder, storedCheek]) else { continue }
            picture = PatchDrawing(context: context).painting(picture, in: area) { patch in
                SkinRetoucher.lifting(
                    patch, under: storedUnder, cheek: storedCheek, amount: amount)
            }
        }
        return picture
    }
}
