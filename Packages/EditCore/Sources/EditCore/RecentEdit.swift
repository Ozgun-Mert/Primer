import Foundation

/// One edit that the user can continue: the photo's format, the recipe, and when it changed.
public struct RecentEdit: Codable, Equatable, Identifiable, Sendable {
    /// Tells this edit apart from all others, and names its folder.
    public let id: UUID

    /// The format of the original photo, which the saved photo keeps.
    public let format: PhotoFormat

    /// Everything the user changed so far.
    public var recipe: EditRecipe

    /// When the edit was last changed, so the newest comes first.
    public var changed: Date

    /// Creates an edit for a photo that was just opened.
    public init(id: UUID = UUID(), format: PhotoFormat, recipe: EditRecipe, changed: Date) {
        self.id = id
        self.format = format
        self.recipe = recipe
        self.changed = changed
    }
}
