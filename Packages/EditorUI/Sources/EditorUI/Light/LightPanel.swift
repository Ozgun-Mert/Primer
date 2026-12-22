import EditCore
import SwiftUI

/// The four light sliders. Each one starts in the middle, where it changes nothing.
struct LightPanel: View {
    let model: EditorModel

    /// True while a finger moves a slider. VoiceOver moves sliders in steps without a finger,
    /// and each of its steps is kept at once.
    @State private var isMoving = false

    var body: some View {
        VStack(spacing: 8) {
            sliderRow("Brightness", value: \.brightness)
            sliderRow("Contrast", value: \.contrast)
            sliderRow("Warmth", value: \.warmth)
            sliderRow("Colour", value: \.colour)
        }
        .padding(.horizontal)
    }

    private func sliderRow(_ name: LocalizedStringKey, value: WritableKeyPath<LightEdit, Double>)
        -> some View
    {
        VStack(alignment: .leading, spacing: 2) {
            Text(name, bundle: .module)
                .font(.callout)
            Slider(
                value: binding(for: value), in: LightEdit.range,
                onEditingChanged: { moving in
                    isMoving = moving
                    if !moving { model.finishSliding() }
                }
            )
            .frame(minHeight: 44)
            .accessibilityLabel(Text(name, bundle: .module))
        }
    }

    private func binding(for value: WritableKeyPath<LightEdit, Double>) -> Binding<Double> {
        Binding {
            model.shownRecipe.light[keyPath: value]
        } set: { newValue in
            var recipe = model.shownRecipe
            recipe.light[keyPath: value] = EditorModel.snapped(newValue)
            if isMoving {
                model.slide(to: recipe)
            } else {
                model.change(to: recipe)
            }
        }
    }
}
