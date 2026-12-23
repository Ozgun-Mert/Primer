/// The colour maths of makeup, from docs/ARCHITECTURE.md, section 7.
///
/// Makeup shifts colours instead of covering them: every pixel of an area moves by the same
/// amount in OKLab, so it keeps its difference from the area's average, and texture, shine and
/// shadows survive. The numbers are start values.
public enum MakeupColour {
    /// Lightness moves only half as much as colour, which protects the natural shading.
    public static let lightnessShare = 0.5

    /// At the start strength, a shade moves the colour by this much, so it shows on every skin
    /// tone without looking painted.
    public static let subtleChange = 0.03...0.12

    /// At the start strength, the shift covers this share of the way to the shade, within
    /// `subtleChange`.
    static let shareOfTheWay = 0.5

    /// How far every pixel of an area moves, for an area of the given average colour.
    ///
    /// The shift points towards the shade and never goes past it.
    public static func shift(from average: OKLab, to shade: OKLab, strength: Double) -> OKLab {
        let way = OKLab(
            lightness: (shade.lightness - average.lightness) * lightnessShare,
            greenRed: shade.greenRed - average.greenRed,
            blueYellow: shade.blueYellow - average.blueYellow)
        let wayLength = way.distance(to: OKLab(lightness: 0, greenRed: 0, blueYellow: 0))
        guard wayLength > 0.000_1, strength > 0 else {
            return OKLab(lightness: 0, greenRed: 0, blueYellow: 0)
        }
        let startLength = min(
            wayLength,
            min(max(wayLength * shareOfTheWay, subtleChange.lowerBound), subtleChange.upperBound))
        let length = min(startLength * strength / MakeupChoice.startStrength, wayLength)
        let scale = length / wayLength
        return OKLab(
            lightness: way.lightness * scale, greenRed: way.greenRed * scale,
            blueYellow: way.blueYellow * scale)
    }

    /// One pixel, as light amounts in sRGB, moved by the shift.
    public static func applying(_ shift: OKLab, to pixel: RGBColour) -> RGBColour {
        let colour = OKLab(linear: pixel)
        return OKLab(
            lightness: colour.lightness + shift.lightness,
            greenRed: colour.greenRed + shift.greenRed,
            blueYellow: colour.blueYellow + shift.blueYellow
        ).linear
    }
}
