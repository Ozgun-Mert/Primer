/// Whiter teeth, brighter eyes and fixed red eyes, from docs/ARCHITECTURE.md, section 8. Each
/// maximum is limited, so the result never looks artificial.
public enum TeethAndEyes {
    /// At the maximum, teeth lose this share of their yellow. Start value.
    static let largestWhitening = 0.6

    /// At the maximum, teeth get this much lighter in OKLab. Start value.
    static let largestTeethLift = 0.05

    /// At the maximum, eyes get this much lighter in OKLab. Start value.
    public static let largestEyeLift = 0.05

    /// Teeth are at least this light in OKLab, which gums, lips and the tongue are not.
    /// Start value.
    static let teethLightness = 0.6...0.7

    /// Gums, lips and the tongue are at least this red in OKLab, and teeth are not, even when
    /// they are yellow. Start value.
    static let lipRedness = 0.03...0.05

    /// Teeth have at most this much colour in OKLab. Start value.
    static let teethColour = 0.09...0.12

    /// Reduces the yellow of the bright, pale pixels inside the mouth, and lightens them a
    /// little. Gums, lips and the tongue have more colour and stay as they are.
    public static func whitening(
        _ patch: MakeupPatch, inside mouth: MakeupOutline, amount: Double
    ) -> (patch: MakeupPatch, weights: [Double])? {
        let share = min(max(amount, 0), 1)
        guard share > 0 else { return nil }
        return patch.changing(inside: mouth) { colour in
            let chroma = (colour.greenRed * colour.greenRed + colour.blueYellow * colour.blueYellow)
                .squareRoot()
            let light = ramp(colour.lightness, teethLightness)
            let pale = (1 - ramp(chroma, teethColour)) * (1 - ramp(colour.greenRed, lipRedness))
            let weight = light * pale * share
            let yellow = max(colour.blueYellow, 0)
            let changed = OKLab(
                lightness: colour.lightness + largestTeethLift * (1 - colour.lightness) * weight,
                greenRed: colour.greenRed,
                blueYellow: colour.blueYellow - yellow * largestWhitening * weight)
            return (changed, light * pale)
        }
    }

    /// Lightens the visible part of the eyes a little.
    public static func brightening(
        _ patch: MakeupPatch, inside eye: MakeupOutline, amount: Double
    ) -> (patch: MakeupPatch, weights: [Double])? {
        let share = min(max(amount, 0), 1)
        guard share > 0 else { return nil }
        return patch.changing(inside: eye) { colour in
            var changed = colour
            changed.lightness += largestEyeLift * share
            return (changed, 1)
        }
    }

    /// Turns the red of a pupil lit by the flash into a dark grey. A blue, green or brown iris
    /// has little red and stays.
    public static func fixingRedEye(
        _ patch: MakeupPatch, inside pupil: MakeupOutline
    ) -> (patch: MakeupPatch, weights: [Double])? {
        patch.changing(inside: pupil) { colour in
            let red = colour.greenRed - abs(colour.blueYellow) * 0.5
            let weight = ramp(red, 0.05...0.1)
            let changed = OKLab(
                lightness: colour.lightness * (1 - 0.6 * weight),
                greenRed: colour.greenRed * (1 - weight),
                blueYellow: colour.blueYellow * (1 - 0.7 * weight))
            return (changed, weight)
        }
    }

    /// 0 below the range, 1 above it, and smooth in between.
    static func ramp(_ value: Double, _ range: ClosedRange<Double>) -> Double {
        let share = min(
            max((value - range.lowerBound) / (range.upperBound - range.lowerBound), 0), 1)
        return share * share * (3 - 2 * share)
    }
}

extension MakeupPatch {
    /// The patch with each pixel inside the outline changed in OKLab, blended by the outline's
    /// coverage and the weight the change gives back. Pixels with no weight keep their exact
    /// values. Nil when nothing changes.
    func changing(
        inside outline: MakeupOutline, _ change: (OKLab) -> (colour: OKLab, weight: Double)
    ) -> (patch: MakeupPatch, weights: [Double])? {
        var changed = self
        var weights = [Double](repeating: 0, count: area.width * area.height)
        for row in 0..<area.height {
            for column in 0..<area.width {
                let index = row * area.width + column
                let coverage = outline.coverage(x: area.x + column, y: area.y + row)
                guard coverage > 0 else { continue }
                let old = colour(at: index)
                let result = change(OKLab(linear: old))
                let weight = coverage * result.weight
                guard weight > 0 else { continue }
                let new = result.colour.linear
                changed.pixels[index * 4] = Float(old.red + (new.red - old.red) * coverage)
                changed.pixels[index * 4 + 1] = Float(
                    old.green + (new.green - old.green) * coverage)
                changed.pixels[index * 4 + 2] = Float(old.blue + (new.blue - old.blue) * coverage)
                weights[index] = weight
            }
        }
        return weights.contains { $0 > 0 } ? (changed, weights) : nil
    }
}
