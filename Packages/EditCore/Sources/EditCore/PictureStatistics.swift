/// What Auto measures in a small copy of the photo: how light it is, how much of the range
/// from black to white it uses, and whether it has a colour cast.
public struct PictureStatistics: Equatable, Sendable {
    /// The tone that 2% of the pixels are darker than, from 0 for black to 1 for white.
    public var darkTone: Double

    /// The tone that half of the pixels are darker than.
    public var middleTone: Double

    /// The tone that 98% of the pixels are darker than.
    public var lightTone: Double

    /// The average red, green and blue of the neutral pixels, from 0 to 1. Skin-coloured pixels
    /// are left out, so a portrait doesn't look like a colour cast.
    public var neutralColour: (red: Double, green: Double, blue: Double)

    /// The average colourfulness, from 0 for grey to 1 for pure colours.
    public var colourfulness: Double

    /// Measures red, green and blue bytes, three for each pixel, as screens show them.
    public init(rgb bytes: [UInt8]) {
        var tones = [Int](repeating: 0, count: 256)
        var neutral = (red: 0.0, green: 0.0, blue: 0.0, count: 0.0)
        var colourfulness = 0.0
        let pixelCount = bytes.count / 3
        for index in 0..<pixelCount {
            let pixel = RGBPixel(bytes: bytes, at: index * 3)
            tones[pixel.tone] += 1
            colourfulness += pixel.colourfulness
            if !pixel.looksLikeSkin, pixel.isMidTone {
                neutral = (
                    neutral.red + pixel.red, neutral.green + pixel.green,
                    neutral.blue + pixel.blue, neutral.count + 1
                )
            }
        }
        darkTone = Self.tone(below: 0.02, in: tones, of: pixelCount)
        middleTone = Self.tone(below: 0.5, in: tones, of: pixelCount)
        lightTone = Self.tone(below: 0.98, in: tones, of: pixelCount)
        let count = max(neutral.count, 1)
        neutralColour =
            neutral.count > 0
            ? (neutral.red / count, neutral.green / count, neutral.blue / count) : (0.5, 0.5, 0.5)
        self.colourfulness = pixelCount > 0 ? colourfulness / Double(pixelCount) : 0
    }

    public static func == (first: PictureStatistics, second: PictureStatistics) -> Bool {
        first.darkTone == second.darkTone && first.middleTone == second.middleTone
            && first.lightTone == second.lightTone
            && first.neutralColour == second.neutralColour
            && first.colourfulness == second.colourfulness
    }

    /// The tone that the given share of pixels are darker than.
    private static func tone(below share: Double, in tones: [Int], of count: Int) -> Double {
        let wanted = Double(count) * share
        var seen = 0
        for (tone, pixels) in tones.enumerated() {
            seen += pixels
            if Double(seen) >= wanted {
                return Double(tone) / 255
            }
        }
        return 1
    }
}

/// One pixel as screens show it, with what Auto needs to know about it.
private struct RGBPixel {
    let red: Double
    let green: Double
    let blue: Double

    init(bytes: [UInt8], at index: Int) {
        red = Double(bytes[index]) / 255
        green = Double(bytes[index + 1]) / 255
        blue = Double(bytes[index + 2]) / 255
    }

    /// The brightness people see, from 0 to 255, weighted like Rec. 709.
    var tone: Int {
        let lightness = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return min(max(Int((lightness * 255).rounded()), 0), 255)
    }

    var colourfulness: Double {
        let highest = max(red, green, blue)
        guard highest > 0 else { return 0 }
        return (highest - min(red, green, blue)) / highest
    }

    /// Neither in deep shadow nor blown out, so its colour can be trusted.
    var isMidTone: Bool {
        (0.15...0.9).contains(Double(tone) / 255)
    }

    /// Skin of every tone is more red than green and more green than blue, and only moderately
    /// colourful. Such pixels don't count towards a colour cast.
    var looksLikeSkin: Bool {
        red > green && green > blue && (0.1...0.7).contains(colourfulness)
    }
}
