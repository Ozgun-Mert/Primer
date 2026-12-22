import EditCore
import PhotoEngine

/// Auto's part of the editor: one tap corrects light, colour and a tilted horizon, a second
/// tap takes it off again.
extension EditorModel {
    /// True while Auto's correction is in the recipe.
    var isAutoOn: Bool {
        history.current.auto != nil
    }

    /// Switches Auto on or off, as one step that Undo can take back.
    func toggleAuto() async {
        guard !isAutoOn else {
            var recipe = history.current
            recipe.auto = nil
            change(to: recipe)
            return
        }
        if measuredAuto == nil {
            let photo = photo
            // Measuring reads the photo and asks Vision, so it runs away from the screen.
            measuredAuto = await Task.detached { AutoAnalysis.edit(for: photo) }.value
        }
        var recipe = history.current
        recipe.auto = measuredAuto
        change(to: recipe)
    }
}
