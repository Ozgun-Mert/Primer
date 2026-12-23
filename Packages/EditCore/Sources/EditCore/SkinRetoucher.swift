/// Even skin and lighter dark circles, from docs/ARCHITECTURE.md, section 8.
public enum SkinRetoucher {
    /// The finest detail, such as pores and lines, is smaller than this share of the face's
    /// width, and is never smoothed. Start value.
    static let detailShare = 0.006

    /// Blotches and uneven colour are about this share of the face's width. Start value.
    static let evenShare = 0.04

    /// At the slider's maximum, the broad colour moves this share of the way to its smooth
    /// version, so the skin never looks painted. Start value.
    static let largestEvening = 0.85

    /// At the slider's maximum, the area under the eyes moves this share of the way to the
    /// cheek's colour. Start value.
    static let largestLift = 0.7

    /// How far around an area the even-skin blur reaches, in pixels, for a face of the given
    /// width. A patch must reach this far past the outline.
    public static func reach(faceWidth: Double) -> Int {
        Int((faceWidth * evenShare).rounded(.up)) * 3 + Int((faceWidth * detailShare).rounded(.up))
            * 3
    }

    /// Smooths only the broad colour of the skin and puts the fine detail back, so pores and
    /// lines stay. `amount` runs from 0 to 1.
    public static func evening(
        _ patch: MakeupPatch, inside skin: MakeupOutline, faceWidth: Double, amount: Double
    ) -> (patch: MakeupPatch, weights: [Double])? {
        guard amount > 0, case .success(let mask) = patch.mask(for: skin) else { return nil }
        let fine = max(Int((faceWidth * detailShare).rounded()), 1)
        let even = max(Int((faceWidth * evenShare).rounded()), 2)
        let weight = Channel(
            width: patch.area.width, height: patch.area.height, values: mask.weights)
        let blurredWeight = weight.blurred(radius: even)
        let share = min(max(amount, 0), 1) * largestEvening
        var painted = patch
        for (index, channel) in patch.channels.enumerated() {
            let broad = channel.blurred(radius: fine)
            let weighted = Channel(
                width: broad.width, height: broad.height,
                values: zip(broad.values, mask.weights).map { $0 * $1 })
            let smooth = weighted.blurred(radius: even)
            for pixel in mask.weights.indices where mask.weights[pixel] > 0 {
                let smoothBroad = smooth.values[pixel] / max(blurredWeight.values[pixel], 1e-6)
                let change = (smoothBroad - broad.values[pixel]) * share * mask.weights[pixel]
                painted.pixels[pixel * 4 + index] = Float(channel.values[pixel] + change)
            }
        }
        return (painted, mask.weights)
    }

    /// Moves the colour under an eye towards the colour of the cheek next to it. `amount` runs
    /// from 0 to 1.
    public static func lifting(
        _ patch: MakeupPatch, under: MakeupOutline, cheek: MakeupOutline, amount: Double
    ) -> (patch: MakeupPatch, weights: [Double])? {
        guard amount > 0, case .success(let area) = patch.mask(for: under),
            case .success(let cheekArea) = patch.mask(for: cheek)
        else { return nil }
        let share = min(max(amount, 0), 1) * largestLift
        let shift = OKLab(
            lightness: (cheekArea.average.lightness - area.average.lightness) * share,
            greenRed: (cheekArea.average.greenRed - area.average.greenRed) * share,
            blueYellow: (cheekArea.average.blueYellow - area.average.blueYellow) * share)
        return (patch.shifted(by: shift, weights: area.weights), area.weights)
    }
}

extension MakeupPatch {
    /// The patch with every pixel moved by the shift in OKLab, times its weight.
    func shifted(by shift: OKLab, weights: [Double]) -> MakeupPatch {
        var shifted = self
        for index in weights.indices where weights[index] > 0 {
            let weight = weights[index]
            let partShift = OKLab(
                lightness: shift.lightness * weight, greenRed: shift.greenRed * weight,
                blueYellow: shift.blueYellow * weight)
            let colour = MakeupColour.applying(partShift, to: self.colour(at: index))
            shifted.pixels[index * 4] = Float(colour.red)
            shifted.pixels[index * 4 + 1] = Float(colour.green)
            shifted.pixels[index * 4 + 2] = Float(colour.blue)
        }
        return shifted
    }
}
