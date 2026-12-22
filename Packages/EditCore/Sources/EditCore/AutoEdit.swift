/// What Auto changes: the light and colour it measured, and the turn that levels a tilted
/// horizon. The measured values are kept in the recipe, so the saved photo looks exactly like
/// the preview.
public struct AutoEdit: Codable, Equatable, Sendable {
    /// The light and colour correction.
    public var light: LightEdit

    /// How far to turn the upright photo, in radians, counter-clockwise when positive.
    public var turn: Double

    /// Creates Auto's correction from its light settings and its turn.
    public init(light: LightEdit, turn: Double) {
        self.light = light
        self.turn = turn
    }
}
