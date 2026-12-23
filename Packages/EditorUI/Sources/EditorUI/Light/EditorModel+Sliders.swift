import EditCore

/// The sliders' part of the editor: a moving slider is drawn at once, and becomes one step for
/// Undo when the finger lifts.
extension EditorModel {
    /// Slider positions this close to the middle snap to it, because a finger can't hit the
    /// exact middle, and the middle must change nothing at all.
    static let middleSnap = 0.03

    /// The recipe the sliders show: the moving one, or the current one.
    var shownRecipe: EditRecipe {
        draftRecipe ?? history.current
    }

    /// Draws a recipe while a slider moves, without making an undo step yet.
    func slide(to recipe: EditRecipe) {
        draftRecipe = recipe
        draw(recipe)
    }

    /// Keeps where the slider was let go, as one step for Undo.
    func finishSliding() {
        guard let recipe = draftRecipe else { return }
        draftRecipe = nil
        change(to: recipe)
    }

    /// A slider position, snapped to the middle when it is close.
    static func snapped(_ value: Double) -> Double {
        abs(value) < middleSnap ? 0 : value
    }

    /// Opens or closes a tool's controls below the photo.
    func toggle(_ tool: EditorTool) {
        openTool = openTool == tool ? nil : tool
    }
}
