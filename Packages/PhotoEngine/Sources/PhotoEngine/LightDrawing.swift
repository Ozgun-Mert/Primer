import CoreImage
import EditCore

/// Draws the four light sliders and the filter onto a picture, using the numbers from
/// `LightEdit` and `FilterEdit`.
///
/// A slider in the middle and a filter without strength are skipped completely, so they change
/// nothing at all.
enum LightDrawing {
    /// The picture with the light settings applied.
    static func applying(_ light: LightEdit, to picture: CIImage) -> CIImage {
        var picture = picture
        if light.exposureStops != 0 {
            picture = picture.applyingFilter(
                "CIExposureAdjust", parameters: [kCIInputEVKey: light.exposureStops])
        }
        if light.contrastFactor != 1 {
            picture = withContrast(light.contrastFactor, on: picture)
        }
        if light.warmthFactors != (1, 1) {
            let factors = light.warmthFactors
            picture = picture.applyingFilter(
                "CIColorMatrix",
                parameters: [
                    "inputRVector": CIVector(x: factors.red, y: 0, z: 0, w: 0),
                    "inputBVector": CIVector(x: 0, y: 0, z: factors.blue, w: 0),
                ])
        }
        if light.vibrance != 0 {
            picture = picture.applyingFilter(
                "CIVibrance", parameters: [kCIInputAmountKey: light.vibrance])
        }
        return picture
    }

    /// The picture with the filter at its strength, mixed with the picture as it was.
    static func applying(_ filter: FilterEdit, to picture: CIImage) -> CIImage {
        guard filter.isVisible else { return picture }
        let filtered = picture.applyingFilter(filter.look.appleEffect)
        guard filter.strength < 1 else { return filtered }
        return picture.applyingFilter(
            "CIDissolveTransition",
            parameters: [kCIInputTargetImageKey: filtered, kCIInputTimeKey: filter.strength])
    }

    /// Contrast is changed on tones as people see them, around the middle grey, so dark and
    /// light parts move by the same amount to the eye.
    private static func withContrast(_ factor: Double, on picture: CIImage) -> CIImage {
        let offset = 0.5 * (1 - factor)
        return picture.applyingFilter("CILinearToSRGBToneCurve")
            .applyingFilter(
                "CIColorMatrix",
                parameters: [
                    "inputRVector": CIVector(x: factor, y: 0, z: 0, w: 0),
                    "inputGVector": CIVector(x: 0, y: factor, z: 0, w: 0),
                    "inputBVector": CIVector(x: 0, y: 0, z: factor, w: 0),
                    "inputBiasVector": CIVector(x: offset, y: offset, z: offset, w: 0),
                ]
            )
            .applyingFilter("CISRGBToneCurveToLinear")
    }
}

extension FilterLook {
    /// Apple's photo effect behind each filter.
    var appleEffect: String {
        switch self {
        case .vivid: "CIPhotoEffectChrome"
        case .faded: "CIPhotoEffectFade"
        case .retro: "CIPhotoEffectInstant"
        case .warm: "CIPhotoEffectTransfer"
        case .cool: "CIPhotoEffectProcess"
        case .blackAndWhite: "CIPhotoEffectMono"
        case .strongBlackAndWhite: "CIPhotoEffectNoir"
        case .silver: "CIPhotoEffectTonal"
        }
    }
}
