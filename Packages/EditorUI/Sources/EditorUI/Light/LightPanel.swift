import EditCore
import SwiftUI

/// The four light sliders. Each one starts in the middle, where it changes nothing.
struct LightPanel: View {
    let model: EditorModel

    var body: some View {
        VStack(spacing: 8) {
            slider("Brightness", value: \.light.brightness)
            slider("Contrast", value: \.light.contrast)
            slider("Warmth", value: \.light.warmth)
            slider("Colour", value: \.light.colour)
        }
        .padding(.horizontal)
    }

    private func slider(_ name: LocalizedStringKey, value: WritableKeyPath<EditRecipe, Double>)
        -> some View
    {
        RecipeSlider(model: model, name: name, range: LightEdit.range, value: value)
    }
}
