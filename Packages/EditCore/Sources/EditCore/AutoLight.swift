import Foundation

/// Auto's light and colour correction, worked out from what was measured in the photo.
///
/// Every correction is gentle and limited, because Auto must never make a photo look worse.
/// The numbers are start values for the owner's test on ten ordinary photos.
public enum AutoLight {
    /// A well-exposed photo has about half of its pixels darker than this tone.
    static let wantedMiddleTone = 0.45

    /// Auto never moves brightness further than this, so a dark evening stays an evening.
    static let largestBrightness = 0.5

    /// Photos within this many stops of the wanted brightness are a matter of taste, so Auto
    /// leaves them alone.
    static let brightnessLeftAlone = 0.5

    /// Photos that use less than this share of the range from black to white look flat.
    static let fullRange = 0.85

    static let largestContrast = 0.35

    /// Auto never warms or cools further than this.
    static let largestWarmth = 0.4

    /// Photos with less colourfulness than this look washed out.
    static let lowColourfulness = 0.18

    static let colourForWashedOut = 0.15

    /// The light settings that correct the measured photo.
    public static func settings(for picture: PictureStatistics) -> LightEdit {
        LightEdit(
            brightness: brightness(for: picture),
            contrast: contrast(for: picture),
            warmth: warmth(for: picture),
            colour: picture.colourfulness < lowColourfulness ? colourForWashedOut : 0
        )
    }

    private static func brightness(for picture: PictureStatistics) -> Double {
        let middle = max(picture.middleTone, 0.01)
        // Tones on screen are about the square root of light, so twice the tone is four times
        // the light, which is two stops.
        let stops = 2 * log2(wantedMiddleTone / middle)
        guard abs(stops) > brightnessLeftAlone else { return 0 }
        let slider = stops / LightEdit.largestStops
        return limited(slider * 0.5, to: largestBrightness)
    }

    private static func contrast(for picture: PictureStatistics) -> Double {
        let used = picture.lightTone - picture.darkTone
        guard used < fullRange else { return 0 }
        return limited(fullRange - used, to: largestContrast)
    }

    /// Warms a blue cast, measured on neutral pixels only. An orange cast is left alone: warm
    /// light and skin look alike in these numbers, and cooling skin would make it look ill.
    private static func warmth(for picture: PictureStatistics) -> Double {
        let colour = picture.neutralColour
        guard colour.red > 0.01, colour.blue > 0.01 else { return 0 }
        let cast = min(log2(colour.red / colour.blue), 0)
        // Half the cast is corrected, which looks natural and keeps a sunset's warmth.
        let slider = -cast / (2 * LightEdit.largestWarmthChange) * 0.5
        return limited(slider, to: largestWarmth)
    }

    private static func limited(_ value: Double, to largest: Double) -> Double {
        min(max(value, -largest), largest)
    }
}
