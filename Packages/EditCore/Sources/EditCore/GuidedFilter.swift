/// Fits the soft edge of a coarse mask to the edges of a photo, so that single hairs and the
/// outline of a person follow the photo and not the mask's few pixels.
///
/// This is the guided filter by Kaiming He, Jian Sun and Xiaoou Tang (2010). In every small
/// square, the mask is described as the photo's brightness times a number plus another number,
/// so where the photo has an edge, the mask gets the same edge.
public enum GuidedFilter {
    /// The mask with its edges fitted to `guide`, which is the photo's brightness from 0 to 1.
    ///
    /// `radius` is the size of the squares in pixels. `smoothing` keeps flat parts of the
    /// photo from adding noise: brightness changes much smaller than its square root are
    /// treated as flat.
    public static func refined(
        _ mask: GreyPicture, guide: GreyPicture, radius: Int, smoothing: Float
    ) -> GreyPicture {
        let meanGuide = guide.boxMean(radius: radius)
        let meanMask = mask.boxMean(radius: radius)
        let guideSpread = guide.combined(with: guide, *).boxMean(radius: radius)
            .combined(with: meanGuide) { square, mean in square - mean * mean }
        let together = guide.combined(with: mask, *).boxMean(radius: radius)
        var slopes = together.combined(with: meanGuide.combined(with: meanMask, *), -)
        slopes = slopes.combined(with: guideSpread) { shared, spread in
            shared / (spread + smoothing)
        }
        let offsets = meanMask.combined(with: slopes.combined(with: meanGuide, *), -)
        let slope = slopes.boxMean(radius: radius)
        let offset = offsets.boxMean(radius: radius)
        return slope.combined(with: guide, *).combined(with: offset, +).mapped {
            min(max($0, 0), 1)
        }
    }
}
