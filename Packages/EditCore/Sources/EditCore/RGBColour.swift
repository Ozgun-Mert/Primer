import Foundation

/// A colour as amounts of red, green and blue, each from 0 to 1.
public struct RGBColour: Codable, Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    /// Creates a colour from its red, green and blue amounts.
    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

extension RGBColour {
    /// A colour written as screens and design tools write it, such as 0xC2185B, in sRGB.
    public init(hex: Int) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }

    /// The same colour as amounts of light, which the colour maths needs. Screens store colours
    /// with a curve, so that dark tones get more steps.
    public var linear: RGBColour {
        RGBColour(red: Self.linear(red), green: Self.linear(green), blue: Self.linear(blue))
    }

    /// The same colour with the screen's curve, from amounts of light.
    public var withScreenCurve: RGBColour {
        RGBColour(red: Self.curved(red), green: Self.curved(green), blue: Self.curved(blue))
    }

    private static func linear(_ value: Double) -> Double {
        let size = abs(value)
        let light = size <= 0.04045 ? size / 12.92 : pow((size + 0.055) / 1.055, 2.4)
        return value < 0 ? -light : light
    }

    private static func curved(_ value: Double) -> Double {
        let size = abs(value)
        let tone = size <= 0.0031308 ? size * 12.92 : 1.055 * pow(size, 1 / 2.4) - 0.055
        return value < 0 ? -tone : tone
    }
}
