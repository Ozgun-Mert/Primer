/// The usual photo print sizes, with a check for prints that would look blurry.
public enum PrintSize: String, Codable, CaseIterable, Sendable {
    case tenByFifteen
    case thirteenByEighteen
    case twentyByThirty
    case a4

    /// Below this, people can see single pixels in a print held at reading distance.
    public static let sharpPixelsPerInch = 200.0

    private static let millimetresPerInch = 25.4

    /// The shorter side of the print in millimetres.
    public var shortSide: Double {
        switch self {
        case .tenByFifteen: 100
        case .thirteenByEighteen: 130
        case .twentyByThirty: 200
        case .a4: 210
        }
    }

    /// The longer side of the print in millimetres.
    public var longSide: Double {
        switch self {
        case .tenByFifteen: 150
        case .thirteenByEighteen: 180
        case .twentyByThirty: 300
        case .a4: 297
        }
    }

    /// The print's shape, turned the same way as the photo.
    public func shape(for photo: PixelSize) -> CropShape {
        // Tenths of a millimetre keep the exact ratio as whole numbers.
        let upright = CropShape(width: Int(shortSide * 10), height: Int(longSide * 10))
        return photo.width > photo.height ? upright.turned : upright
    }

    /// How many of the cropped photo's pixels each inch of the print gets.
    public func pixelsPerInch(for crop: PixelRect) -> Double {
        Double(max(crop.width, crop.height)) / (longSide / Self.millimetresPerInch)
    }

    /// True when a print of this size from the crop would look blurry.
    public func looksBlurry(from crop: PixelRect) -> Bool {
        pixelsPerInch(for: crop) < Self.sharpPixelsPerInch
    }
}
