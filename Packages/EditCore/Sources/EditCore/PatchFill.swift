/// Fills a gap in a picture with small pieces copied from the rest of the same picture, so
/// that a removed object leaves the background it stood on.
///
/// This is the method by Antonio Criminisi, Patrick Pérez and Kentaro Toyama (2004). The gap is
/// filled from its edge inwards. Pieces where lines run into the gap come first, so stripes and
/// edges continue across it, and every piece is the best-matching piece from the rest of the
/// picture. Its patent, US 6,987,520, is listed as expired.
public struct PatchFill {
    /// Pieces are squares this many pixels from their middle to their edge.
    public static let pieceRadius = 4

    /// Even where no line runs into the gap, the edge keeps moving inwards.
    static let smallestDataTerm = 0.001

    /// The picture whose gap gets filled, with RGBA values as in `MakeupPatch`.
    public let picture: MakeupPatch

    /// True for every pixel of the gap, row by row from the top left.
    public let gap: [Bool]

    /// Creates a fill for a picture and its gap.
    public init(picture: MakeupPatch, gap: [Bool]) {
        precondition(gap.count == picture.area.width * picture.area.height, "One per pixel")
        self.picture = picture
        self.gap = gap
    }

    /// The filled picture, and for every pixel of the gap the pixel it was copied from, as
    /// columns and rows to move by. Pixels outside the gap move by nothing.
    public func filled() -> (picture: MakeupPatch, sources: [PixelOffset]) {
        var state = FillState(fill: self)
        while let target = state.mostUrgentEdgePixel() {
            let source = state.bestSource(for: target)
            state.copy(from: source, to: target)
        }
        return (state.pixels, state.sources)
    }
}

/// How far a copied pixel lies from the pixel it came from.
public struct PixelOffset: Equatable, Sendable {
    /// Columns to the right.
    public var x: Int

    /// Rows down.
    public var y: Int

    /// Creates an offset of the given columns and rows.
    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    /// No offset, for pixels that stay as they are.
    public static let none = PixelOffset(x: 0, y: 0)
}
