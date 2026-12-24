/// A piece of a photo that makeup goes on, as light amounts in sRGB, which may go below 0 and
/// above 1 for colours outside sRGB.
public struct MakeupPatch: Equatable, Sendable {
    /// Where the piece lies on the photo.
    public let area: PixelRect

    /// Red, green, blue and alpha of every pixel, row by row from the top left.
    public var pixels: [Float]

    /// Creates a piece from its place on the photo and its pixels.
    public init(area: PixelRect, pixels: [Float]) {
        precondition(pixels.count == area.width * area.height * 4, "One RGBA value per pixel")
        self.area = area
        self.pixels = pixels
    }

    /// The colour of a pixel, counted row by row from the top left of the piece.
    public func colour(at index: Int) -> RGBColour {
        let start = index * 4
        return RGBColour(
            red: Double(pixels[start]), green: Double(pixels[start + 1]),
            blue: Double(pixels[start + 2]))
    }
}

/// How much makeup each pixel of a patch gets, and the average colour it starts from.
public struct MakeupMask: Equatable, Sendable {
    /// From 0 to 1 for every pixel of the patch, row by row.
    public var weights: [Double]

    /// The average colour of the pixels that get makeup.
    public var average: OKLab
}

extension MakeupPatch {
    /// Pixels whose colour is this far from the area's usual colour are skipped, such as hair,
    /// fingers or glasses. Lightness counts half, so shading isn't skipped. Start value.
    public static let skippedDistance = 0.1

    /// A covered area keeps less than this share of its pixels. Start value.
    public static let smallestKeptShare = 0.5

    /// Which pixels of the patch get makeup inside the outline, skipping pixels whose colour
    /// doesn't belong to the area.
    public func mask(for outline: MakeupOutline) -> Result<MakeupMask, MakeupProblem> {
        var coverage = [Double](repeating: 0, count: area.width * area.height)
        var colours = [OKLab?](repeating: nil, count: coverage.count)
        for row in 0..<area.height {
            for column in 0..<area.width {
                let index = row * area.width + column
                coverage[index] = outline.coverage(x: area.x + column, y: area.y + row)
                if coverage[index] > 0 { colours[index] = OKLab(linear: colour(at: index)) }
            }
        }
        guard let usual = Self.usualColour(colours, coverage) else { return .failure(.covered) }
        return Self.keeping(colours, coverage, near: usual)
    }

    /// The median colour of the pixels well inside the outline, which hair or a finger at the
    /// side don't move much.
    private static func usualColour(_ colours: [OKLab?], _ coverage: [Double]) -> OKLab? {
        let inside = zip(colours, coverage).compactMap { $1 >= 0.5 ? $0 : nil }
        guard !inside.isEmpty else { return nil }
        func median(_ values: [Double]) -> Double { values.sorted()[values.count / 2] }
        return OKLab(
            lightness: median(inside.map(\.lightness)), greenRed: median(inside.map(\.greenRed)),
            blueYellow: median(inside.map(\.blueYellow)))
    }

    private static func keeping(
        _ colours: [OKLab?], _ coverage: [Double], near usual: OKLab
    ) -> Result<MakeupMask, MakeupProblem> {
        var weights = coverage
        var (total, kept) = (0.0, 0.0)
        var sum = OKLab(lightness: 0, greenRed: 0, blueYellow: 0)
        for index in weights.indices {
            guard let colour = colours[index] else { continue }
            let keep = 1 - min(max(usual.skinDistance(to: colour) / skippedDistance - 1, 0) * 2, 1)
            weights[index] *= keep
            total += coverage[index]
            kept += weights[index]
            sum.lightness += colour.lightness * weights[index]
            sum.greenRed += colour.greenRed * weights[index]
            sum.blueYellow += colour.blueYellow * weights[index]
        }
        guard total > 0, kept / total >= smallestKeptShare else { return .failure(.covered) }
        let average = OKLab(
            lightness: sum.lightness / kept, greenRed: sum.greenRed / kept,
            blueYellow: sum.blueYellow / kept)
        return .success(MakeupMask(weights: weights, average: average))
    }
}

extension OKLab {
    /// The distance between two colours where lightness counts half, as shading changes it.
    func skinDistance(to other: OKLab) -> Double {
        let lightness = (self.lightness - other.lightness) * MakeupColour.lightnessShare
        let greenRed = self.greenRed - other.greenRed
        let blueYellow = self.blueYellow - other.blueYellow
        return (lightness * lightness + greenRed * greenRed + blueYellow * blueYellow).squareRoot()
    }
}
