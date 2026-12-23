import Foundation

/// A colour in OKLab, a colour space in which equal distances look about equally different to
/// people. Makeup shifts colours here, so a change looks the same on every skin tone.
///
/// The conversion is Björn Ottosson's published one, from and to linear sRGB.
public struct OKLab: Codable, Hashable, Sendable {
    /// Lightness, from 0 for black to about 1 for white.
    public var lightness: Double

    /// Green, when negative, to red, when positive.
    public var greenRed: Double

    /// Blue, when negative, to yellow, when positive.
    public var blueYellow: Double

    /// Creates a colour from its three OKLab numbers.
    public init(lightness: Double, greenRed: Double, blueYellow: Double) {
        self.lightness = lightness
        self.greenRed = greenRed
        self.blueYellow = blueYellow
    }

    /// The colour of light amounts in sRGB, as from `RGBColour.linear`.
    public init(linear colour: RGBColour) {
        let long =
            0.4122214708 * colour.red + 0.5363325363 * colour.green
            + 0.0514459929 * colour.blue
        let medium =
            0.2119034982 * colour.red + 0.6806995451 * colour.green
            + 0.1073969566 * colour.blue
        let short =
            0.0883024619 * colour.red + 0.2817188376 * colour.green
            + 0.6299787005 * colour.blue
        let (l, m, s) = (cbrt(long), cbrt(medium), cbrt(short))
        lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
        greenRed = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
        blueYellow = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    }

    /// The colour as light amounts in sRGB.
    public var linear: RGBColour {
        let l = lightness + 0.3963377774 * greenRed + 0.2158037573 * blueYellow
        let m = lightness - 0.1055613458 * greenRed - 0.0638541728 * blueYellow
        let s = lightness - 0.0894841775 * greenRed - 1.2914855480 * blueYellow
        let (long, medium, short) = (l * l * l, m * m * m, s * s * s)
        return RGBColour(
            red: 4.0767416621 * long - 3.3077115913 * medium + 0.2309699292 * short,
            green: -1.2684380046 * long + 2.6097574011 * medium - 0.3413193965 * short,
            blue: -0.0041960863 * long - 0.7034186147 * medium + 1.7076147010 * short)
    }

    /// How different two colours look: about 0.02 is just noticeable, 0.1 is clear.
    public func distance(to other: OKLab) -> Double {
        let lightness = self.lightness - other.lightness
        let greenRed = self.greenRed - other.greenRed
        let blueYellow = self.blueYellow - other.blueYellow
        return (lightness * lightness + greenRed * greenRed + blueYellow * blueYellow).squareRoot()
    }
}
