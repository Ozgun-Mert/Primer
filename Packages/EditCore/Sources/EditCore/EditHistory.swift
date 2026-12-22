/// The recipe the photo is drawn with, and the earlier and later recipes for undo and redo.
///
/// Undo never reverses a change step by step. It simply goes back to the recipe from before,
/// which is why every tool gets undo for free.
public struct EditHistory: Equatable, Sendable {
    /// The recipe the photo is drawn with right now.
    public private(set) var current: EditRecipe

    /// Recipes that undo goes back to. The last one is the most recent.
    private var earlier: [EditRecipe] = []

    /// Recipes that redo brings back. The last one is the next to come back.
    private var later: [EditRecipe] = []

    /// Starts with `recipe` and nothing to undo, for a new photo or an edit that is continued.
    public init(startingWith recipe: EditRecipe = EditRecipe()) {
        current = recipe
    }

    /// True when there is a change that undo can take back.
    public var canUndo: Bool { !earlier.isEmpty }

    /// True when there is an undone change that redo can bring back.
    public var canRedo: Bool { !later.isEmpty }

    /// Makes `recipe` the current one, so undo goes back to the recipe from before.
    ///
    /// A new change starts a new path, so the undone changes can no longer be redone,
    /// as in every other editor.
    public mutating func record(_ recipe: EditRecipe) {
        // A tap that changes nothing must not cost the user an extra undo.
        guard recipe != current else { return }
        earlier.append(current)
        current = recipe
        later.removeAll()
    }

    /// Goes back to the recipe from before the last change. Does nothing if there is none.
    public mutating func undo() {
        guard let previous = earlier.popLast() else { return }
        later.append(current)
        current = previous
    }

    /// Brings back the last change that was undone. Does nothing if there is none.
    public mutating func redo() {
        guard let next = later.popLast() else { return }
        earlier.append(current)
        current = next
    }
}
