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
            let painted = patch.shifted(by: shift, weights: mask.weights)
            return (painted, mask)
        }
    }
}
