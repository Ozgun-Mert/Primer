/// A colour as amounts of red, green and blue, each from 0 to 1.
public struct RGBColour: Equatable, Sendable {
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
