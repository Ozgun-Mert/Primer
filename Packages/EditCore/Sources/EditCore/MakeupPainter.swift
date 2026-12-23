/// Puts one shade of makeup on one area of a patch, with the colour maths from `MakeupColour`.
public enum MakeupPainter {
    /// The patch with the shade on the outline, and how much each pixel changed, from 0 to 1.
    ///
    /// Pixels with no weight keep their exact values, so a picture drawn from the result can
    /// leave every pixel outside the area untouched.
    public static func painting(
        _ patch: MakeupPatch, inside outline: MakeupOutline, with choice: MakeupChoice
    ) -> Result<(patch: MakeupPatch, mask: MakeupMask), MakeupProblem> {
        guard let shade = choice.shade else { return .failure(.partNotFound) }
        return patch.mask(for: outline).map { mask in
            let target = OKLab(linear: shade.colour.linear)
            let shift = MakeupColour.shift(
                from: mask.average, to: target, strength: choice.strength)
            var painted = patch
            for index in mask.weights.indices where mask.weights[index] > 0 {
                let weight = mask.weights[index]
                let partShift = OKLab(
                    lightness: shift.lightness * weight, greenRed: shift.greenRed * weight,
                    blueYellow: shift.blueYellow * weight)
                let colour = MakeupColour.applying(partShift, to: patch.colour(at: index))
                painted.pixels[index * 4] = Float(colour.red)
                painted.pixels[index * 4 + 1] = Float(colour.green)
                painted.pixels[index * 4 + 2] = Float(colour.blue)
            }
            return (painted, mask)
        }
    }
}
