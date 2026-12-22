/// Everything the user changed. The original photo is never touched.
///
/// Each tool adds its own part to the recipe in the milestone that builds the tool,
/// so the recipe only holds what the app can already do.
public struct EditRecipe: Codable, Equatable, Sendable {
    /// The format of a saved recipe, so a later app can still read an edit saved today.
    public var version = 1

    /// The light sliders, which act on the whole picture.
    public var light = LightEdit()

    /// Creates a recipe that changes nothing.
    public init() {}
}
