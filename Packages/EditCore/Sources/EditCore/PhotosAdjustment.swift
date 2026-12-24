import Foundation

/// How Primer's recipe is stored inside Apple's Photos app, next to the photo, so Photos can
/// revert to the original and Primer can continue the edit later.
public enum PhotosAdjustment {
    /// Names Primer's recipes among the edits of all apps.
    public static let formatIdentifier = "io.github.ozgun-mert.primer.recipe"

    /// The version of the stored recipe, as `EditRecipe.version` counts it.
    public static let formatVersion = "1"

    /// True when Primer can continue an edit that was stored with this name and version.
    public static func canContinue(formatIdentifier: String, formatVersion: String) -> Bool {
        formatIdentifier == Self.formatIdentifier && formatVersion == Self.formatVersion
    }

    /// The stored form of a recipe.
    public static func data(of recipe: EditRecipe) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(recipe)
    }

    /// The recipe of a stored edit, or nil if it can't be read.
    public static func recipe(from data: Data) -> EditRecipe? {
        try? JSONDecoder().decode(EditRecipe.self, from: data)
    }
}
