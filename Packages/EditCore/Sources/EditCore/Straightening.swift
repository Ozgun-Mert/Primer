import Foundation

/// The geometry of levelling a tilted horizon.
///
/// The photo turns around its middle and is enlarged just enough that no empty corner shows,
/// so it keeps its size in pixels and every crop still fits.
public enum Straightening {
    /// Tilts smaller than this, in radians, are left alone: about half a degree.
    static let smallestTilt = 0.5 * Double.pi / 180

    /// Tilts larger than this are probably meant, such as a photo taken from a slope: ten degrees.
    static let largestTilt = 10 * Double.pi / 180

    /// The turn that levels a horizon Vision measured at `horizonAngle` radians, or 0 when the
    /// tilt is too small to matter or too large to be a mistake.
    public static func turn(forHorizonAngle horizonAngle: Double) -> Double {
        let tilt = abs(horizonAngle)
        guard tilt >= smallestTilt, tilt <= largestTilt else { return 0 }
        return -horizonAngle
    }

    /// How much a photo of this size must be enlarged after turning, so that the turned photo
    /// still covers its whole original frame.
    public static func enlargement(for turn: Double, width: Double, height: Double) -> Double {
        let cosine = abs(cos(turn))
        let sine = abs(sin(turn))
        guard width > 0, height > 0 else { return 1 }
        // The original frame's corners must stay inside the turned photo.
        return max(
            cosine + height / width * sine,
            cosine + width / height * sine
        )
    }
}
