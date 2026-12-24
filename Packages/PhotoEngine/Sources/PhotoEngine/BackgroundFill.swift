import CoreGraphics
import CoreImage

/// Fill background: where a crop reaches past the photo, a soft copy of the background fills
/// in, so a person at the edge can stand in the middle.
///
/// The background without the person is mirrored outwards at every edge and blurred more the
/// further out it goes. The photo itself is never changed.
enum BackgroundFill {
    /// Far out, the copy is blurred this much, as a share of the photo's longer side.
    static let largestBlurShare = 0.03

    /// The blur grows to its largest over this distance from the edge, as a share of the
    /// longer side.
    static let growingShare = 0.2

    /// The picture, unchanged, with a soft copy of its background around it on every side, as
    /// far again as the picture is wide and high. Without a mask, the whole picture is copied.
    static func extended(_ picture: CIImage, mask: CIImage?) -> CIImage {
        let background = mask.map { BackgroundDrawing.emptied(picture, mask: $0) } ?? picture
        let frame = picture.extent
        let side = max(frame.width, frame.height)
        let around = frame.insetBy(dx: -frame.width, dy: -frame.height)
        var copies = background.cropped(to: frame)
        for across in -1...1 {
            for down in -1...1 where across != 0 || down != 0 {
                copies = mirrored(background, across: across, down: down, frame: frame)
                    .composited(over: copies)
            }
        }
        let softened = copies.cropped(to: around).applyingFilter(
            "CIMaskedVariableBlur",
            parameters: [
                "inputMask": distance(from: frame, growing: growingShare * side, around: around),
                kCIInputRadiusKey: largestBlurShare * side,
            ]
        ).cropped(to: around)
        return picture.cropped(to: frame).composited(over: softened)
    }

    /// The picture mirrored at its left or right edge, its top or bottom edge, or both, so it
    /// lies next to `frame` on that side.
    private static func mirrored(_ picture: CIImage, across: Int, down: Int, frame: CGRect)
        -> CIImage
    {
        let flipX: CGFloat = across == 0 ? 1 : -1
        let flipY: CGFloat = down == 0 ? 1 : -1
        let moveX = across < 0 ? 2 * frame.minX : (across > 0 ? 2 * frame.maxX : 0)
        let moveY = down < 0 ? 2 * frame.minY : (down > 0 ? 2 * frame.maxY : 0)
        let flip = CGAffineTransform(a: flipX, b: 0, c: 0, d: flipY, tx: moveX, ty: moveY)
        let place = frame.offsetBy(
            dx: CGFloat(across) * frame.width, dy: CGFloat(down) * frame.height)
        return picture.cropped(to: frame).transformed(by: flip).cropped(to: place)
    }

    /// Black inside `frame`, growing to white at `growing` points outside it.
    private static func distance(from frame: CGRect, growing: Double, around: CGRect)
        -> CIImage
    {
        let edges = [
            (CGPoint(x: frame.minX, y: 0), CGPoint(x: frame.minX - growing, y: 0)),
            (CGPoint(x: frame.maxX, y: 0), CGPoint(x: frame.maxX + growing, y: 0)),
            (CGPoint(x: 0, y: frame.minY), CGPoint(x: 0, y: frame.minY - growing)),
            (CGPoint(x: 0, y: frame.maxY), CGPoint(x: 0, y: frame.maxY + growing)),
        ]
        let ramps = edges.map { start, end in
            CIFilter(
                name: "CILinearGradient",
                parameters: [
                    "inputPoint0": CIVector(cgPoint: start), "inputPoint1": CIVector(cgPoint: end),
                    "inputColor0": CIColor.black, "inputColor1": CIColor.white,
                ]
            )?.outputImage?.cropped(to: around) ?? CIImage.empty()
        }
        return ramps.dropFirst().reduce(ramps[0]) { mask, ramp in
            ramp.applyingFilter(
                "CIMaximumCompositing", parameters: [kCIInputBackgroundImageKey: mask])
        }
    }
}
