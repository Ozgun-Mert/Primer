/// Fits the soft edge of a coarse mask, such as Vision's, to the edges of the photo, so the
/// outline of a person and single hairs follow the photo and not the mask's few pixels.
///
/// Near the edge, every pixel is compared with the colours of the person and of the
/// background close to it: a pixel halfway between them is half person. Then a guided filter
/// (Kaiming He, Jian Sun and Xiaoou Tang, 2010) smooths the result along the photo's edges.
/// Where person and background have almost the same colour, the coarse mask is kept.
public enum MaskEdges {
    /// Colours of person and background are gathered this far around a pixel, as a share of
    /// the picture's longer side. Start value.
    public static let neighbourhoodShare = 0.025

    /// The band near the coarse edge where colours decide, as a share of the longer side.
    public static let bandShare = 0.006

    /// A coarse mask above this counts as surely person, below `1 - sureShare` as surely
    /// background.
    static let sureShare: Float = 0.9

    /// Person and background colours closer than about 0.1 apart can't be told apart, so the
    /// coarse mask counts there. This is that distance squared.
    static let contrastFloor: Float = 0.01

    /// The guided filter's squares, as a share of the longer side, and its smoothing.
    static let smoothingShare = 0.0015
    static let smoothing: Float = 0.0002

    /// The coarse mask, from 0 for background to 1 for person, with its edges fitted to the
    /// photo's red, green and blue, each from 0 to 1 as the screen shows them.
    public static func fitted(_ mask: GreyPicture, to colours: [GreyPicture]) -> GreyPicture {
        precondition(colours.count == 3, "Red, green and blue")
        let side = Double(max(mask.width, mask.height))
        func pixels(_ share: Double, atLeast smallest: Int) -> Int {
            max(Int((side * share).rounded()), smallest)
        }
        let neighbourhood = pixels(neighbourhoodShare, atLeast: 4)
        let fromColours = colourFit(mask, colours, radius: neighbourhood)
        let band = nearEdge(mask, radius: pixels(bandShare, atLeast: 2))
        let mixed = GreyPicture(
            width: mask.width, height: mask.height,
            values: (0..<mask.values.count).map { index in
                let weight = band.values[index]
                return weight * fromColours.values[index] + (1 - weight) * mask.values[index]
            })
        let brightness = GreyPicture(
            width: mask.width, height: mask.height,
            values: (0..<mask.values.count).map { index in
                (colours[0].values[index] + colours[1].values[index] + colours[2].values[index]) / 3
            })
        return GuidedFilter.refined(
            mixed, guide: brightness, radius: pixels(smoothingShare, atLeast: 1),
            smoothing: smoothing)
    }

    /// How much each pixel lies in the band along the coarse edge, from 0 to 1.
    static func nearEdge(_ mask: GreyPicture, radius: Int) -> GreyPicture {
        mask.boxMean(radius: radius).mapped { mean in
            min(1, 8 * mean * (1 - mean))
        }
    }

    /// For every pixel, how far its colour lies between the background's and the person's
    /// colours nearby, and how sure that is: 0 where both colours are alike or unknown.
    static func colourFit(_ mask: GreyPicture, _ colours: [GreyPicture], radius: Int)
        -> GreyPicture
    {
        let person = mask.mapped { $0 > sureShare ? 1 : 0 }
        let background = mask.mapped { $0 < 1 - sureShare ? 1 : 0 }
        let personColours = localAverages(colours, weights: person, radius: radius)
        let backgroundColours = localAverages(colours, weights: background, radius: radius)
        var values = mask.values
        for index in values.indices {
            guard let front = personColours[index], let back = backgroundColours[index] else {
                continue
            }
            var along: Float = 0
            var length: Float = 0
            for channel in 0..<3 {
                let difference = front[channel] - back[channel]
                along += (colours[channel].values[index] - back[channel]) * difference
                length += difference * difference
            }
            let share = min(max(along / max(length, .leastNonzeroMagnitude), 0), 1)
            let sureness = length / (length + contrastFloor)
            values[index] = sureness * share + (1 - sureness) * mask.values[index]
        }
        return GreyPicture(width: mask.width, height: mask.height, values: values)
    }

    /// The average colour of the weighted pixels near each pixel, or nil where none is near.
    private static func localAverages(
        _ colours: [GreyPicture], weights: GreyPicture, radius: Int
    ) -> [[Float]?] {
        let total = weights.boxMean(radius: radius)
        let sums = colours.map { $0.combined(with: weights, *).boxMean(radius: radius) }
        return total.values.indices.map { index in
            let weight = total.values[index]
            guard weight > 0.02 else { return nil }
            return sums.map { $0.values[index] / weight }
        }
    }
}
